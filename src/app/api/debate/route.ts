import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { GoogleGenAI } from "@google/genai";
import OpenAI from "openai";
import { decryptSecret } from "@/lib/crypto";
import { computeArenaPoints } from "@/lib/scoring";
import {
  KNOWLEDGE_TAXONOMY,
  getDomainLabel,
  getSubdomainLabel,
  inferTaxonomyFromTopicHeuristic,
  normalizeDomainId,
  normalizeSubdomainId,
} from "@/lib/taxonomy";

const DEFAULT_ANGLES = [
  "Adopt an evidence-based empirical and scientific mechanism approach.",
  "Adopt a rigorous philosophical, conceptual, and epistemological approach.",
  "Adopt a systemic, historical, and sociocultural long-term approach.",
  "Adopt a critical and skeptical approach: question hidden assumptions, biases, and framing limits.",
  "Adopt a forward-looking, ethical, and pragmatic approach focused on consequences and edge cases.",
];

interface EvaluationContribution {
  participantIndex: number;
  label: string;
  model: string;
  argumentsText: string;
}

interface ParsedJudgeScore {
  score: number;
  rationale: string;
}

function estimateTokens(input: string, output: string): number {
  const totalChars = (input?.length ?? 0) + (output?.length ?? 0);
  return Math.max(1, Math.round(totalChars / 4));
}

function withTimeout<T>(promise: Promise<T>, ms: number, label: string): Promise<T> {
  const safeMs = Math.min(120000, Math.max(5000, Number(ms) || 25000));
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      reject(new Error(`Timeout (${Math.round(safeMs / 1000)}s) — ${label}`));
    }, safeMs);
    promise
      .then((val) => {
        clearTimeout(timer);
        resolve(val);
      })
      .catch((err) => {
        clearTimeout(timer);
        reject(err);
      });
  });
}

function isRateLimitError(err: unknown): boolean {
  const msg = err instanceof Error ? err.message : String(err ?? "");
  return (
    msg.includes("429") ||
    msg.toLowerCase().includes("rate limit") ||
    msg.toLowerCase().includes("free-models-per-day") ||
    msg.toLowerCase().includes("quota")
  );
}

function clampScore(val: unknown): number {
  const num = Number(val);
  if (Number.isNaN(num)) return 50;
  return Math.round(Math.min(100, Math.max(0, num)) * 100) / 100;
}

function stripCodeFences(rawText: string): string {
  const lines = rawText.trim().split(/\r?\n/);
  const filtered = lines.filter((line) => !line.trim().startsWith("```"));
  return filtered.join("\n").trim();
}

function parseJudgeEvaluations(
  rawText: string,
  contributions: EvaluationContribution[]
): Map<number, ParsedJudgeScore> {
  const result = new Map<number, ParsedJudgeScore>();
  const cleaned = stripCodeFences(rawText);

  const jsonMatch = cleaned.match(/\{[\s\S]*\}/);
  if (jsonMatch) {
    try {
      const parsed = JSON.parse(jsonMatch[0]) as {
        evaluations?: Array<{
          participantIndex?: number;
          score?: number;
          rationale?: string;
        }>;
      };
      if (Array.isArray(parsed.evaluations)) {
        for (const item of parsed.evaluations) {
          if (typeof item.participantIndex === "number") {
            result.set(item.participantIndex, {
              score: clampScore(item.score),
              rationale:
                typeof item.rationale === "string" && item.rationale.trim()
                  ? item.rationale.trim()
                  : "Évaluation de la force argumentative par l'orchestrateur.",
            });
          }
        }
      }
    } catch {
      // Fallback
    }
  }

  for (const c of contributions) {
    if (!result.has(c.participantIndex)) {
      const lenBonus = Math.min(12, Math.round(c.argumentsText.length / 80));
      result.set(c.participantIndex, {
        score: clampScore(58 + lenBonus),
        rationale:
          "Score estimé par l'orchestrateur sur la clarté et la structuration des arguments.",
      });
    }
  }

  return result;
}

function parseClassificationResponse(
  rawText: string,
  topicText: string
): { domainId: string; subdomainId: string } {
  const fallback = inferTaxonomyFromTopicHeuristic(topicText);
  const cleaned = stripCodeFences(rawText);

  const match = cleaned.match(/\{[\s\S]*\}/);
  if (match) {
    try {
      const parsed = JSON.parse(match[0]) as {
        domainId?: string;
        subdomainId?: string;
      };
      const domId = normalizeDomainId(parsed.domainId || fallback.domainId);
      const subId = normalizeSubdomainId(
        domId,
        parsed.subdomainId || fallback.subdomainId
      );
      return { domainId: domId, subdomainId: subId };
    } catch {
      // Fallback
    }
  }
  return fallback;
}

const FALLBACK_GEMINI_MODELS = [
  "gemini-2.5-flash",
  "gemini-2.5-flash-lite",
  "gemini-2.0-flash",
];

async function discoverLiveGeminiModels(ai: GoogleGenAI): Promise<string[]> {
  try {
    const discovered: string[] = [];
    const pager = await ai.models.list({ config: { pageSize: 100 } });
    for await (const m of pager) {
      const rawName = typeof m.name === "string" ? m.name : "";
      const cleanId = rawName.replace(/^models\//, "").trim();
      const lower = cleanId.toLowerCase();
      if (!cleanId || !lower.includes("gemini")) continue;
      if (
        lower.includes("embedding") ||
        lower.includes("imagen") ||
        lower.includes("veo") ||
        lower.includes("aqa")
      ) {
        continue;
      }
      const actions = Array.isArray(m.supportedActions) ? m.supportedActions : [];
      const supportsGen =
        actions.length === 0 ||
        actions.some((a) => String(a).toLowerCase().includes("generate"));
      if (supportsGen && !discovered.includes(cleanId)) {
        discovered.push(cleanId);
      }
    }
    return discovered.length > 0 ? discovered : FALLBACK_GEMINI_MODELS;
  } catch {
    return FALLBACK_GEMINI_MODELS;
  }
}

async function discoverLiveOpenRouterFreeModels(
  openrouterKey: string,
  desiredCount: number
): Promise<string[]> {
  try {
    const res = await fetch("https://openrouter.ai/api/v1/models", {
      headers: openrouterKey ? { Authorization: `Bearer ${openrouterKey}` } : {},
      cache: "no-store",
    });
    if (!res.ok) return ["openrouter/free"];

    const json = (await res.json()) as {
      data?: Array<{
        id?: string;
        pricing?: { prompt?: string; completion?: string };
      }>;
    };

    const liveFree: string[] = [];
    for (const item of json.data ?? []) {
      const id = typeof item.id === "string" ? item.id.trim() : "";
      if (!id) continue;
      const isFreePricing =
        item.pricing?.prompt === "0" && item.pricing?.completion === "0";
      const isFreeVariant = id.endsWith(":free") || id === "openrouter/free";
      if ((isFreeVariant || isFreePricing) && !liveFree.includes(id)) {
        liveFree.push(id);
      }
    }

    if (liveFree.length === 0) return ["openrouter/free"];
    return liveFree.slice(0, Math.max(desiredCount, liveFree.length));
  } catch {
    return ["openrouter/free"];
  }
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
async function insertDebateFlexible(supabase: any, payload: Record<string, unknown>) {
  const candidates: Array<Record<string, unknown>> = [
    payload,
    (() => {
      const copy = { ...payload };
      delete copy.domain_id;
      delete copy.subdomain_id;
      return copy;
    })(),
    (() => {
      const copy = { ...payload };
      delete copy.domain;
      delete copy.subdomain;
      return copy;
    })(),
    (() => {
      const copy = { ...payload };
      delete copy.domain_id;
      delete copy.subdomain_id;
      delete copy.domain;
      delete copy.subdomain;
      delete copy.orchestrator_model;
      return copy;
    })(),
  ];

  let lastErr: { message?: string } | null = null;
  for (const row of candidates) {
    const { data, error } = await supabase
      .from("debates")
      .insert(row)
      .select()
      .single();
    if (!error && data) {
      return { data, error: null };
    }
    lastErr = error;
    const msg = String(error?.message ?? "");
    if (!msg.includes("schema cache") && !msg.includes("column")) {
      break;
    }
  }
  return { data: null, error: lastErr };
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
async function updateDebateFlexible(supabase: any, debateId: string, payload: Record<string, unknown>) {
  const candidates: Array<Record<string, unknown>> = [
    payload,
    (() => {
      const copy = { ...payload };
      delete copy.domain_id;
      delete copy.subdomain_id;
      return copy;
    })(),
    (() => {
      const copy = { ...payload };
      delete copy.domain;
      delete copy.subdomain;
      return copy;
    })(),
    (() => {
      const copy = { ...payload };
      delete copy.domain_id;
      delete copy.subdomain_id;
      delete copy.domain;
      delete copy.subdomain;
      delete copy.orchestrator_model;
      return copy;
    })(),
  ];

  for (const row of candidates) {
    const { error } = await supabase
      .from("debates")
      .update(row)
      .eq("id", debateId);
    if (!error) return;
    const msg = String(error?.message ?? "");
    if (!msg.includes("schema cache") && !msg.includes("column")) {
      return;
    }
  }
}

export async function POST(req: Request) {
  try {
    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace("Bearer ", "");
    if (!token) {
      return NextResponse.json(
        { error: "Non authentifié." },
        { status: 401 }
      );
    }

    const supabase = createClient(
      process.env.NEXT_PUBLIC_SUPABASE_URL!,
      process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
      {
        global: { headers: { Authorization: `Bearer ${token}` } },
      }
    );

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const body = await req.json();
    const {
      step,
      debateId,
      topic,
      domainId: rawDomainId,
      subdomainId: rawSubdomainId,
      mode,
      geminiKey: rawGeminiKey,
      openrouterKey: rawOpenRouterKey,
      participantCount,
      orchestratorSelectionMode,
      orchestratorModel,
      modelSelectionMode,
      distinctLlmsOnly,
      selectedModels,
      orchestratorTimeoutMs,
      lockedOrchestratorModel,
      lockedParticipantModels,
      emphasisLevel,
      participantTimeoutMs,
      payload,
    } = body;

    if (step === "load") {
      try {
        if (!debateId || typeof debateId !== "string") {
          return NextResponse.json({ error: "debateId manquant." }, { status: 400 });
        }

        const { data: debate, error: debateErr } = await supabase
          .from("debates")
          .select("*")
          .eq("id", debateId)
          .single();

        if (debateErr || !debate) {
          return NextResponse.json(
            { error: debateErr?.message || "Débat introuvable ou accès refusé." },
            { status: 404 }
          );
        }

        const normalizedDebate = {
          ...debate,
          domain_id: debate.domain_id || debate.domain || "philosophy-ethics",
          subdomain_id:
            debate.subdomain_id || debate.subdomain || "epistemology-knowledge",
        };

        const { data: messages, error: msgErr } = await supabase
          .from("debate_messages")
          .select("*")
          .eq("debate_id", debateId)
          .order("created_at", { ascending: true });

        if (msgErr) {
          return NextResponse.json(
            { error: `Erreur chargement messages : ${msgErr.message}` },
            { status: 500 }
          );
        }

        const { data: evaluations, error: evalErr } = await supabase
          .from("debate_evaluations")
          .select("*")
          .eq("debate_id", debateId);

        if (evalErr) {
          return NextResponse.json(
            { error: `Erreur chargement évaluations : ${evalErr.message}` },
            { status: 500 }
          );
        }

        return NextResponse.json({
          debate: normalizedDebate,
          messages: messages ?? [],
          evaluations: evaluations ?? [],
        });
      } catch (err: unknown) {
    const message =
      err instanceof Error
        ? `${err.name}: ${err.message}`
        : String(err ?? "Erreur interne inconnue.");
    return NextResponse.json({ error: message }, { status: 500 });
  }
    }
    if (step === "delete") {
      if (!debateId) {
        return NextResponse.json({ error: "debateId manquant." }, { status: 400 });
      }

      await supabase.from("debate_evaluations").delete().eq("debate_id", debateId);
      await supabase.from("debate_messages").delete().eq("debate_id", debateId);

      const { error: delErr } = await supabase
        .from("debates")
        .delete()
        .eq("id", debateId);

      if (delErr) {
        return NextResponse.json(
          { error: `Suppression impossible : ${delErr.message}` },
          { status: 500 }
        );
      }

      return NextResponse.json({ deletedId: debateId });
    }

    let geminiKey = typeof rawGeminiKey === "string" ? rawGeminiKey.trim() : "";
    let openrouterKey =
      typeof rawOpenRouterKey === "string" ? rawOpenRouterKey.trim() : "";

    if (!geminiKey || !openrouterKey) {
      const { data: storedKeys } = await supabase
        .from("user_api_keys")
        .select("gemini_key_enc, openrouter_key_enc")
        .eq("user_id", user.id)
        .maybeSingle();

      if (!geminiKey && storedKeys?.gemini_key_enc) {
        geminiKey = decryptSecret(storedKeys.gemini_key_enc);
      }
      if (!openrouterKey && storedKeys?.openrouter_key_enc) {
        openrouterKey = decryptSecret(storedKeys.openrouter_key_enc);
      }
    }

    if (!geminiKey || !openrouterKey) {
      return NextResponse.json(
        { error: "Les clés Gemini et OpenRouter sont requises." },
        { status: 400 }
      );
    }

    const isDialogueMode = mode === "dialogue";
    const clampedEmphasis = Math.min(10, Math.max(1, Number(emphasisLevel) || 5));
    const emphasisRule = (() => {
      if (clampedEmphasis <= 2) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Be courteous, polite, warm, and empathetic. Acknowledge the opponent's perspective respectfully before offering your nuance.`;
      }
      if (clampedEmphasis <= 4) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Keep a calm, measured, and constructive tone while firmly defending your position.`;
      }
      if (clampedEmphasis <= 6) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Use a direct, clear, and engaging tone with firm argumentative pushback.`;
      }
      if (clampedEmphasis <= 8) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Be incisive, sharp, and hard-hitting on flaws in the opponent's reasoning (e.g., pointing out weak premises or logical leaps like "Cet argument ne tient pas la route, car..." or "Votre point de vue suggère que... et donc..."), while remaining strictly respectful and free of insults or profanity.`;
      }
      return `EMPHASIS LEVEL (${clampedEmphasis}/10): Be fiercely incisive, relentless, and rhetorically devastating against weak arguments and logical fallacies (e.g., dismantling flaws directly with sharp rhetorical force without insults, slurs, or rudeness; never be impolite or abusive toward the person).`;
    })();
    const count = isDialogueMode
      ? 2
      : Math.min(5, Math.max(2, Number(participantCount) || 2));
    const orchTimeout = Number(orchestratorTimeoutMs) || 25000;
    const partTimeout = Number(participantTimeoutMs) || 25000;
    const topicRef = String(topic || payload?.topic || "").trim();
    const isManual = modelSelectionMode === "manual";
    const isManualOrch =
      orchestratorSelectionMode === "manual" &&
      typeof orchestratorModel === "string" &&
      orchestratorModel.trim().length > 0;

    const langRule =
      "CRITICAL LANGUAGE RULE: Write your entire response strictly in the exact same language as the user's topic / problem statement. Never switch languages.";

    const enforceDistinct = !isManual && Boolean(distinctLlmsOnly);
    let distinctWarning: string | null = null;
    const liveFreePool = isManual
      ? []
      : await discoverLiveOpenRouterFreeModels(openrouterKey, Math.max(count + 2, 6));

    const resolvedModels: string[] =
      isManual && Array.isArray(selectedModels)
        ? Array.from({ length: count }, (_, i) =>
            typeof selectedModels[i] === "string" && selectedModels[i].trim()
              ? selectedModels[i].trim()
              : "openrouter/free"
          )
        : (() => {
            if (!enforceDistinct || liveFreePool.length === 0) {
              return Array.from(
                { length: count },
                (_, i) => liveFreePool[i % liveFreePool.length] || "openrouter/free"
              );
            }
            const chosen: string[] = [];
            for (const candidate of liveFreePool) {
              if (!chosen.includes(candidate)) {
                chosen.push(candidate);
              }
              if (chosen.length === count) break;
            }
            const uniqueCount = chosen.length;
            if (uniqueCount < count) {
              distinctWarning =
                `LLMs distincts actif : seulement ${uniqueCount} LLM(s) distinct(s) disponible(s) pour ${count} participant(s) ; certains tours réutilisent le mÃªme modèle.`;
            }
            while (chosen.length < count) {
              chosen.push(liveFreePool[chosen.length % liveFreePool.length] || "openrouter/free");
            }
            return chosen;
          })();

    const finalParticipantModels: string[] = Array.from({ length: count }, (_, i) => {
      const lockedVal =
        Array.isArray(lockedParticipantModels) && typeof lockedParticipantModels[i] === "string"
          ? lockedParticipantModels[i].trim()
          : "";
      if (lockedVal) return lockedVal;
      return resolvedModels[i] || "openrouter/free";
    });

    const activeParticipants = Array.from({ length: count }, (_, idx) => ({
      id: finalParticipantModels[idx] || "openrouter/free",
      label: isDialogueMode
        ? `IA ${idx + 1}`
        : `Participant ${String.fromCharCode(65 + idx)}`,
      angle: DEFAULT_ANGLES[idx % DEFAULT_ANGLES.length],
    }));

    const ai = new GoogleGenAI({ apiKey: geminiKey });
    const openrouter = new OpenAI({
      baseURL: "https://openrouter.ai/api/v1",
      apiKey: openrouterKey,
    });

    let cachedGeminiModels: string[] | null = null;
    async function getGeminiModels(): Promise<string[]> {
      if (cachedGeminiModels !== null) return cachedGeminiModels;
      cachedGeminiModels = await discoverLiveGeminiModels(ai);
      return cachedGeminiModels;
    }

    async function askOrchestrator(
      prompt: string
    ): Promise<{ text: string; modelUsed: string; tokensUsed: number; notice?: string }> {
      if (typeof lockedOrchestratorModel === "string" && lockedOrchestratorModel.trim().length > 0) {
        const fixedModel = lockedOrchestratorModel.trim();
        try {
          if (fixedModel.startsWith("gemini")) {
            const res = await withTimeout(
              ai.models.generateContent({ model: fixedModel, contents: prompt }),
              orchTimeout,
              `Orchestrateur verrouille Gemini (${fixedModel})`
            );
            if (res.text) {
              const apiTokens = res.usageMetadata?.totalTokenCount;
              return {
                text: res.text,
                modelUsed: fixedModel,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(prompt, res.text),
              };
            }
          } else {
            const completion = await withTimeout(
              openrouter.chat.completions.create({
                model: fixedModel,
                messages: [{ role: "user", content: prompt }],
              }),
              orchTimeout,
              `Orchestrateur verrouille OpenRouter (${fixedModel})`
            );
            const text = completion.choices[0]?.message?.content;
            if (text) {
              const apiTokens = completion.usage?.total_tokens;
              return {
                text,
                modelUsed: completion.model || fixedModel,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(prompt, text),
              };
            }
          }
        } catch {
          // Repli vers la chaine standard si le modele verrouille est indisponible sur cet appel
        }
      }
      if (isManualOrch) {
        const rawSpec = orchestratorModel.trim();
        if (rawSpec.startsWith("google:")) {
          const gModel = rawSpec.replace(/^google:/, "");
          try {
            const res = await withTimeout(
              ai.models.generateContent({ model: gModel, contents: prompt }),
              orchTimeout,
              `Orchestrateur Gemini (${gModel})`
            );
            if (res.text) {
              const apiTokens = res.usageMetadata?.totalTokenCount;
              return {
                text: res.text,
                modelUsed: gModel,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(prompt, res.text),
              };
            }
          } catch (err) {
            const msg = err instanceof Error ? err.message : String(err ?? "");
            return {
              text: `Erreur orchestrateur choisi (${gModel}) : ${msg}`,
              modelUsed: gModel,
              tokensUsed: estimateTokens(prompt, msg),
              notice: `L'orchestrateur sélectionné (${gModel}) a rencontré une erreur : ${msg}`,
            };
          }
        } else {
          const orModel = rawSpec.startsWith("openrouter:")
            ? rawSpec.replace(/^openrouter:/, "")
            : rawSpec;
          try {
            const completion = await withTimeout(
              openrouter.chat.completions.create({
                model: orModel,
                messages: [{ role: "user", content: prompt }],
              }),
              orchTimeout,
              `Orchestrateur OpenRouter (${orModel})`
            );
            const text = completion.choices[0]?.message?.content;
            if (text) {
              const apiTokens = completion.usage?.total_tokens;
              return {
                text,
                modelUsed: completion.model || orModel,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(prompt, text),
              };
            }
          } catch (err) {
            const msg = err instanceof Error ? err.message : String(err ?? "");
            return {
              text: `Erreur orchestrateur choisi (${orModel}) : ${msg}`,
              modelUsed: orModel,
              tokensUsed: estimateTokens(prompt, msg),
              notice: `L'orchestrateur sélectionné (${orModel}) a rencontré une erreur : ${msg}`,
            };
          }
        }
      }

      const usedModelsSet = new Set(resolvedModels.map((m) => m.trim()));
      const geminiModelsAll = await getGeminiModels();
      const geminiModels = enforceDistinct
        ? geminiModelsAll.filter((m) => !usedModelsSet.has(m) && !usedModelsSet.has(`google/${m}`))
        : geminiModelsAll;
      let geminiHitQuota = false;
      let lastGeminiErr = "";

      for (const model of geminiModels) {
        try {
          const res = await withTimeout(
            ai.models.generateContent({ model, contents: prompt }),
            orchTimeout,
            `Gemini (${model})`
          );
          if (res.text) {
            const apiTokens = res.usageMetadata?.totalTokenCount;
            return {
              text: res.text,
              modelUsed: model,
              tokensUsed:
                typeof apiTokens === "number" && apiTokens > 0
                  ? apiTokens
                  : estimateTokens(prompt, res.text),
            };
          }
        } catch (err) {
          lastGeminiErr = err instanceof Error ? err.message : String(err ?? "");
          if (isRateLimitError(err)) {
            geminiHitQuota = true;
          }
        }
      }

      try {
        const fallback = await withTimeout(
          openrouter.chat.completions.create({
            model: (() => {
              if (!enforceDistinct) return "openrouter/free";
              const unused = liveFreePool.find((m) => !usedModelsSet.has(m));
              return unused || "openrouter/free";
            })(),
            messages: [{ role: "user", content: prompt }],
          }),
          orchTimeout,
          "Orchestration de secours (OpenRouter)"
        );
        const text = fallback.choices[0]?.message?.content;
        if (text) {
          const apiTokens = fallback.usage?.total_tokens;
          return {
            text,
            modelUsed: fallback.model || "openrouter/free",
            tokensUsed:
              typeof apiTokens === "number" && apiTokens > 0
                ? apiTokens
                : estimateTokens(prompt, text),
            notice: geminiHitQuota
              ? "Quota/limite Gemini atteinte : bascule de l'orchestrateur sur OpenRouter (openrouter/free)."
              : geminiModels.length === 0
                ? "Aucun modèle Gemini détecté dynamiquement : bascule de l'orchestrateur sur OpenRouter (openrouter/free)."
                : `Gemini indisponible (${lastGeminiErr || "erreur"}) : bascule de l'orchestrateur sur OpenRouter (openrouter/free).`,
          };
        }
      } catch (err) {
        if (isRateLimitError(err)) {
          const fallbackTxt =
            "Limite quotidienne des modèles gratuits OpenRouter atteinte (429 free-models-per-day).";
          return {
            text: fallbackTxt,
            modelUsed: "limite-429",
            tokensUsed: estimateTokens(prompt, fallbackTxt),
            notice:
              "Limite quotidienne OpenRouter atteinte (429 free-models-per-day). Ajoutez 10 crédits sur https://openrouter.ai/settings/credits pour débloquer 1000 requêtes/jour.",
          };
        }
      }

      const failTxt = "Aucun moteur d'orchestration n'a pu répondre dans le délai imparti.";
      return {
        text: failTxt,
        modelUsed: "indisponible",
        tokensUsed: estimateTokens(prompt, failTxt),
        notice:
          "Orchestration en échec : vérifiez vos clés/quotas ou augmentez le timeout de l'orchestrateur.",
      };
    }

    async function askParticipant(
      preferredModel: string,
      systemPrompt: string,
      userMessage: string,
      manualMode: boolean
    ): Promise<{ modelUsed: string; text: string; tokensUsed: number; notice?: string }> {
      const candidates = manualMode
        ? [preferredModel]
        : preferredModel === "openrouter/free"
          ? ["openrouter/free"]
          : [preferredModel, "openrouter/free"];

      let hitDailyLimit = false;

      for (const model of candidates) {
        try {
          const completion = await withTimeout(
            openrouter.chat.completions.create({
              model,
              messages: [
                { role: "system", content: systemPrompt },
                { role: "user", content: userMessage },
              ],
            }),
            partTimeout,
            `OpenRouter (${model})`
          );
          const text = completion.choices[0]?.message?.content;
          if (text) {
            const apiTokens = completion.usage?.total_tokens;
            return {
              modelUsed: completion.model || model,
              text,
              tokensUsed:
                typeof apiTokens === "number" && apiTokens > 0
                  ? apiTokens
                  : estimateTokens(`${systemPrompt}\n${userMessage}`, text),
            };
          }
        } catch (err) {
          if (isRateLimitError(err)) {
            hitDailyLimit = true;
          }
          if (manualMode) {
            const msg =
              err instanceof Error ? err.message : "Erreur d'appel au modèle";
            const errText = `[${model}] ${msg}`;
            return {
              modelUsed: model,
              text: errText,
              tokensUsed: estimateTokens(`${systemPrompt}\n${userMessage}`, errText),
              notice: isRateLimitError(err)
                ? `Limite quotidienne OpenRouter atteinte (429 free-models-per-day) pour ${model}. Ajoutez 10 crédits sur https://openrouter.ai/settings/credits pour débloquer 1000 requêtes/jour.`
                : undefined,
            };
          }
        }
      }

      if (hitDailyLimit) {
        const usedModelsSet = new Set(resolvedModels.map((m) => m.trim()));
      const geminiModelsAll = await getGeminiModels();
      const geminiModels = enforceDistinct
        ? geminiModelsAll.filter((m) => !usedModelsSet.has(m) && !usedModelsSet.has(`google/${m}`))
        : geminiModelsAll;
        for (const gModel of geminiModels) {
          try {
            const geminiFallback = await withTimeout(
              ai.models.generateContent({
                model: gModel,
                contents: `${systemPrompt}\n\n${userMessage}`,
              }),
              partTimeout,
              `Secours Gemini (${gModel})`
            );
            if (geminiFallback.text) {
              const apiTokens = geminiFallback.usageMetadata?.totalTokenCount;
              return {
                modelUsed: `${gModel} (bascule)`,
                text: geminiFallback.text,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(`${systemPrompt}\n${userMessage}`, geminiFallback.text),
                notice:
                  "Limite quotidienne OpenRouter (429 free-models-per-day) atteinte : bascule automatique sur Gemini.",
              };
            }
          } catch {
            // Next Gemini model
          }
        }

        const limTxt =
          "Limite quotidienne des modèles gratuits OpenRouter atteinte (429 free-models-per-day).";
        return {
          modelUsed: preferredModel || "limite-429",
          text: limTxt,
          tokensUsed: estimateTokens(`${systemPrompt}\n${userMessage}`, limTxt),
          notice:
            "Limite quotidienne OpenRouter atteinte (429 free-models-per-day). Ajoutez 10 crédits sur https://openrouter.ai/settings/credits pour débloquer 1000 requêtes/jour.",
        };
      }

      const noReplyTxt = "Aucun modèle gratuit n'a répondu dans le délai imparti.";
      return {
        modelUsed: preferredModel || "indisponible",
        text: noReplyTxt,
        tokensUsed: estimateTokens(`${systemPrompt}\n${userMessage}`, noReplyTxt),
      };
    }

    if (step === "classify") {
      if (!topicRef) {
        return NextResponse.json({ error: "Sujet manquant." }, { status: 400 });
      }
      const catalogText = KNOWLEDGE_TAXONOMY.map(
        (d) =>
          `- domainId="${d.id}" (${d.label}): subdomains = [${d.subdomains
            .map((s) => `"${s.id}" (${s.label})`)
            .join(", ")}]`
      ).join("\n");

      const classifyPrompt = `You are a taxonomy classifier. Classify the user's debate/dialogue topic into ONE canonical domainId and ONE canonical subdomainId from the allowed list below.
Allowed taxonomy:
${catalogText}

Topic: "${topicRef}"
Output ONLY valid JSON with this exact shape:
{"domainId":"...","subdomainId":"..."}`;

      const orchRes = await askOrchestrator(classifyPrompt);
      const classified = parseClassificationResponse(orchRes.text, topicRef);

      return NextResponse.json({
        domainId: classified.domainId,
        subdomainId: classified.subdomainId,
        tokensUsed: orchRes.tokensUsed,
        notice: orchRes.notice,
      });
    }

    if (step === "create") {
      if (!topicRef) {
        return NextResponse.json({ error: "Sujet manquant." }, { status: 400 });
      }
      const heuristic = inferTaxonomyFromTopicHeuristic(topicRef);
      const resolvedDomainId = normalizeDomainId(
        rawDomainId || heuristic.domainId
      );
      const resolvedSubdomainId = normalizeSubdomainId(
        resolvedDomainId,
        rawSubdomainId || heuristic.subdomainId
      );

      const { data: debate, error } = await insertDebateFlexible(supabase, {
        user_id: user.id,
        topic: topicRef,
        domain: getDomainLabel(resolvedDomainId),
        subdomain: getSubdomainLabel(resolvedDomainId, resolvedSubdomainId),
        domain_id: resolvedDomainId,
        subdomain_id: resolvedSubdomainId,
        orchestrator_model: isManualOrch ? orchestratorModel.trim() : "auto",
        mode: isDialogueMode ? "dialogue" : "debate",
        status: "in_progress",
      });

      if (error || !debate) {
        return NextResponse.json(
          { error: `Création impossible : ${error?.message ?? "erreur inconnue"}` },
          { status: 500 }
        );
      }
      return NextResponse.json({
        debateId: debate.id,
        domainId: resolvedDomainId,
        subdomainId: resolvedSubdomainId,
      });
    }

    const resolvedDomainId = normalizeDomainId(
      rawDomainId || inferTaxonomyFromTopicHeuristic(topicRef).domainId
    );
    const resolvedSubdomainId = normalizeSubdomainId(
      resolvedDomainId,
      rawSubdomainId || inferTaxonomyFromTopicHeuristic(topicRef).subdomainId
    );

    if (step === "framing") {
      const orchRes = await askOrchestrator(
        isDialogueMode
          ? `${langRule}
Topic classification IDs: domain=${resolvedDomainId}, subdomain=${resolvedSubdomainId}
User topic / theme: "${topicRef}"
You are a dialogue orchestrator setting up a dynamic exchange between 2 distinct AI models.
Introduce the theme concisely (max 3 short sentences) to launch their conversation.`
          : `${langRule}
Topic classification IDs: domain=${resolvedDomainId}, subdomain=${resolvedSubdomainId}
User topic / idea: "${topicRef}"
You are a rigorous philosophical and scientific debate orchestrator.
Formulate a clear, sharp problem statement (max 4 lines) opening a multi-perspective debate with ${count} participants.`
      );
      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 1,
        speaker_role: "orchestrator",
        model_used: orchRes.modelUsed,
        content: orchRes.text,
      });
      await updateDebateFlexible(supabase, debateId, {
        orchestrator_model: orchRes.modelUsed,
        domain: getDomainLabel(resolvedDomainId),
        subdomain: getSubdomainLabel(resolvedDomainId, resolvedSubdomainId),
        domain_id: resolvedDomainId,
        subdomain_id: resolvedSubdomainId,
      });

      return NextResponse.json({
        framing: orchRes.text,
        orchestratorModelUsed: orchRes.modelUsed,
        sessionParticipantModels: finalParticipantModels,
        distinctWarning,
        tokensUsed: orchRes.tokensUsed,
        notice: orchRes.notice,
      });
    }

    if (step === "dialogue_reply") {
      const { participantIndex, roundNumber, framing, transcript } = payload;
      const idx = Number(participantIndex) === 1 ? 1 : 0;
      const round = Math.max(1, Number(roundNumber) || 1);
      const p = activeParticipants[idx];
      const historyStr = Array.isArray(transcript)
        ? (transcript as Array<{ speaker: string; text: string }>)
            .map((tItem) => `${tItem.speaker}: ${tItem.text}`)
            .join("\n")
        : "";

      const transcriptList = Array.isArray(transcript)
        ? (transcript as Array<{ speaker?: string; participantIndex?: number; text?: string }>)
        : [];
      const ownPriorArgs = transcriptList
        .filter((item) => item.participantIndex === idx && typeof item.text === "string" && item.text.trim())
        .map((item) => item.text!.trim());
      const opponentCounterArgs = transcriptList
        .filter((item) => item.participantIndex !== idx && item.participantIndex !== undefined && typeof item.text === "string" && item.text.trim())
        .map((item) => item.text!.trim());

      const ownHistoryText =
        ownPriorArgs.length > 0
          ? ownPriorArgs.map((arg, k) => `- Turn ${k + 1} (you): ${arg}`).join("\n")
          : "- None yet (first turn for you).";
      const opponentHistoryText =
        opponentCounterArgs.length > 0
          ? opponentCounterArgs.map((arg, k) => `- Opponent reply ${k + 1}: ${arg}`).join("\n")
          : "- None yet.";

      const sys = `${langRule}
You are ${p.label} in a live AI dialogue. ${p.angle}
${emphasisRule}
${ownPriorArgs.length === 0
  ? "FIRST TURN RULE: Present your own core thesis and main argument clearly and constructively first; do NOT open with an attack on the opponent yet."
  : "DIALOGUE PROGRESSION RULES:\n1. Never repeat your earlier wording or restate points you already made; advance the argument with a new angle, distinction, or implication.\n2. Directly address the opponent's latest counter-arguments rather than talking past them."}
STRICT CONSTRAINT: Reply in AT MOST 2 SHORT SENTENCES. Direct, incisive, conversational, no bullet points or preambles.`;

      const msg = `Theme: "${topicRef}"
Framing: ${framing}

Your own previous arguments (DO NOT repeat these):
${ownHistoryText}

Opponent's counter-arguments to answer:
${opponentHistoryText}

Full transcript so far:
${historyStr || "(Opening reply)"}

Your next reply (build on your previous stance, answer the opponent's counter-arguments, advance the debate in AT MOST 2 short sentences):`;
      const reply = await askParticipant(p.id, sys, msg, isManual);

      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: round,
        speaker_role: `participant_${idx + 1}`,
        model_used: reply.modelUsed,
        content: reply.text,
      });

      return NextResponse.json({
        index: idx,
        round,
        label: p.label,
        modelUsed: reply.modelUsed,
        text: reply.text,
        tokensUsed: reply.tokensUsed,
        notice: reply.notice,
      });
    }

    if (step === "participant_turn1") {
      const { participantIndex, framing } = payload;
      const p = activeParticipants[participantIndex] ?? activeParticipants[0];
      const sys = `${langRule}
You are ${p.label} in a multi-AI debate. ${p.angle}
Be concise (max 140 words), sharp, with no introductory filler.`;
      const reply = await askParticipant(
        p.id,
        sys,
        `User topic: "${topicRef}"\nProblem statement: ${framing}`,
        isManual
      );

      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 1,
        speaker_role: `participant_${participantIndex + 1}`,
        model_used: reply.modelUsed,
        content: reply.text,
      });

      return NextResponse.json({
        index: participantIndex,
        label: p.label,
        modelUsed: reply.modelUsed,
        text: reply.text,
        tokensUsed: reply.tokensUsed,
        notice: reply.notice,
      });
    }

    if (step === "followup") {
      const { framing, replies1 } = payload;
      const formatted = (replies1 as Array<{ label: string; text: string }>)
        .map((r) => `- ${r.label}: ${r.text}`)
        .join("\n");

      const orchRes = await askOrchestrator(
        `${langRule}
User topic: "${topicRef}"
Problem statement: ${framing}

Round 1 contributions:
${formatted}

Analyze convergences, tensions, and blind spots across these arguments, then ask a sharp follow-up question (max 4 lines) prompting participants to address the key objections.`
      );

      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 2,
        speaker_role: "orchestrator",
        model_used: orchRes.modelUsed,
        content: orchRes.text,
      });

      return NextResponse.json({
        followUp: orchRes.text,
        tokensUsed: orchRes.tokensUsed,
        notice: orchRes.notice,
      });
    }

    if (step === "participant_turn2") {
      const { participantIndex, framing, reply1Text, followUp } = payload;
      const p = activeParticipants[participantIndex] ?? activeParticipants[0];
      const sys = `${langRule}
You are ${p.label}. ${p.angle}
Respond rigorously to the follow-up question and competing viewpoints (max 140 words).`;
      const msg = `User topic: "${topicRef}"\nProblem statement: ${framing}\nYour Round 1 argument: ${reply1Text}\nOrchestrator follow-up: ${followUp}`;
      const reply = await askParticipant(p.id, sys, msg, isManual);

      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 2,
        speaker_role: `participant_${participantIndex + 1}`,
        model_used: reply.modelUsed,
        content: reply.text,
      });

      return NextResponse.json({
        index: participantIndex,
        label: p.label,
        modelUsed: reply.modelUsed,
        text: reply.text,
        tokensUsed: reply.tokensUsed,
        notice: reply.notice,
      });
    }

    if (step === "summary") {
      const {
        framing,
        replies1,
        followUp,
        replies2,
        dialogueEntries,
        contributions: rawContributions,
      } = payload;

      const orchPrompt = isDialogueMode
        ? `${langRule}
Theme: "${topicRef}"
Framing: ${framing}

Dialogue exchange:
${(dialogueEntries as Array<{ speaker: string; text: string }>)
  ?.map((d) => `- ${d.speaker}: ${d.text}`)
  .join("\n")}

Summarize the key insights, points of agreement/tension, and takeaway from this dialogue.`
        : `${langRule}
User topic: "${topicRef}"
Problem statement: ${framing}

Round 1:
${(replies1 as Array<{ label: string; text: string }>)
  ?.map((r) => `- ${r.label}: ${r.text}`)
  .join("\n")}
${followUp ? `\nFollow-up:\n${followUp}` : ""}
${
  Array.isArray(replies2) && replies2.length > 0
    ? `\nFollow-up responses:\n${(replies2 as Array<{ label: string; text: string }>)
        .map((r) => `- ${r.label}: ${r.text}`)
        .join("\n")}`
    : ""
}

Write a structured 3-part report:
1. Mapping of positions and approaches defended
2. Key points of friction and argumentative limits
3. State of consensus and avenues for further philosophical or scientific inquiry.`;

      const orchRes = await askOrchestrator(orchPrompt);

      const contributions: EvaluationContribution[] = Array.isArray(rawContributions)
        ? (rawContributions as EvaluationContribution[])
        : [];

      let totalEvalTokens = 0;
      let combinedNotice = orchRes.notice;
      const savedEvaluations: Array<{
          participantIndex: number;
          participantModel: string;
          participantLabel: string;
          persuasionScore: number;
          pointsEarned: number;
          isWinner: boolean;
          judgeRationale: string;
        }> = [];

      if (contributions.length > 0 && debateId) {
        const judgePrompt = `You are an impartial debate judge evaluating ONLY persuasive force and argumentative quality (0.0 to 100.0).
CRITICAL RULES:
- Never judge or penalize/reward participants based on their ideological, political, moral, or philosophical stance or opinion.
- Judge strictly on: logical rigor, clarity, relevance of evidence/reasoning, responsiveness to counterarguments, and persuasiveness.
- Output ONLY valid JSON with this exact shape:
{"evaluations":[{"participantIndex":0,"score":78.5,"rationale":"Short justification in the debate language"}]}

Topic: "${topicRef}"
Participants:
${contributions
  .map(
    (c) =>
      `- participantIndex=${c.participantIndex}, label="${c.label}", model="${c.model}":\n${c.argumentsText}`
  )
  .join("\n\n")}`;

        const judgeRes = await askOrchestrator(judgePrompt);
        totalEvalTokens = judgeRes.tokensUsed;
        if (judgeRes.notice && !combinedNotice) {
          combinedNotice = judgeRes.notice;
        }

        const parsedMap = parseJudgeEvaluations(judgeRes.text, contributions);
        const scoredRows = contributions.map((c) => {
          const evalItem = parsedMap.get(c.participantIndex) ?? {
            score: 60,
            rationale: "Évaluation argumentative de l'orchestrateur.",
          };
          return {
            participantIndex: c.participantIndex,
            participantModel: c.model,
            participantLabel: c.label,
            persuasionScore: evalItem.score,
            judgeRationale: evalItem.rationale,
          };
        });

        const maxScore = scoredRows.reduce(
          (acc, row) => Math.max(acc, row.persuasionScore),
          -1
        );

        const rowsToInsert = scoredRows.map((row) => ({
          debate_id: debateId,
          user_id: user.id,
          domain: getDomainLabel(resolvedDomainId),
          subdomain: getSubdomainLabel(resolvedDomainId, resolvedSubdomainId),
          domain_id: resolvedDomainId,
          subdomain_id: resolvedSubdomainId,
          mode: isDialogueMode ? "dialogue" : "debate",
          orchestrator_model: judgeRes.modelUsed || orchRes.modelUsed,
          participant_model: row.participantModel,
          participant_label: row.participantLabel,
          persuasion_score: row.persuasionScore,
          is_winner: maxScore >= 0 && row.persuasionScore === maxScore,
          judge_rationale: row.judgeRationale,
        }));

        await supabase.from("debate_evaluations").delete().eq("debate_id", debateId);
        const { error: evalInsertErr } = await supabase
          .from("debate_evaluations")
          .insert(rowsToInsert);

        if (evalInsertErr) {
          const errDetail = `Erreur insertion debate_evaluations : ${evalInsertErr.message}`;
          combinedNotice = combinedNotice ? `${combinedNotice} | ${errDetail}` : errDetail;
        }

        if (!evalInsertErr) {
          for (const r of rowsToInsert) {
            const ptsBreakdown = computeArenaPoints({
              persuasionScore: r.persuasion_score,
              isWinner: r.is_winner,
              mode: isDialogueMode ? "dialogue" : "debate",
            });
            const ptsInfo = computeArenaPoints({
              persuasionScore: r.persuasion_score,
              isWinner: r.is_winner,
              mode: isDialogueMode ? "dialogue" : "debate",
            });
            savedEvaluations.push({
              participantIndex:
                scoredRows.find(
                  (s) =>
                    s.participantModel === r.participant_model &&
                    s.participantLabel === r.participant_label
                )?.participantIndex ?? 0,
              participantModel: r.participant_model,
              participantLabel: r.participant_label,
              persuasionScore: r.persuasion_score,
              pointsEarned: ptsInfo.pointsEarned,
              isWinner: r.is_winner,
              judgeRationale: r.judge_rationale ?? "",
            });
          }
        }
      }

      await updateDebateFlexible(supabase, debateId, {
        status: "completed",
        consensus_summary: orchRes.text,
        orchestrator_model: orchRes.modelUsed,
        domain: getDomainLabel(resolvedDomainId),
        subdomain: getSubdomainLabel(resolvedDomainId, resolvedSubdomainId),
        domain_id: resolvedDomainId,
        subdomain_id: resolvedSubdomainId,
      });

      return NextResponse.json({
        summary: orchRes.text,
        orchestratorModelUsed: orchRes.modelUsed,
        sessionParticipantModels: finalParticipantModels,
        distinctWarning,
        evaluations: savedEvaluations,
        tokensUsed: orchRes.tokensUsed + totalEvalTokens,
        notice: combinedNotice,
      });
    }

    return NextResponse.json({ error: "Étape inconnue." }, { status: 400 });
  } catch (err: unknown) {
    const message =
      err instanceof Error
        ? `${err.name}: ${err.message}`
        : String(err ?? "Erreur interne inconnue.");
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
