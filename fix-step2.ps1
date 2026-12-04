$ErrorActionPreference = "Stop"
$ProjectRoot = "C:\debat-ia-web"

function Write-Utf8NoBom([string]$RelPath, [string]$Content) {
  $FullPath = Join-Path $ProjectRoot $RelPath
  $Parent = Split-Path -Parent $FullPath
  if (-not (Test-Path $Parent)) {
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
  }
  $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
  Write-Host "  [OK] $RelPath" -ForegroundColor Green
}

Write-Host "Correction encodage et build Next.js dans $ProjectRoot..." -ForegroundColor Cyan

# 1. src/lib/taxonomy.ts (ASCII pur + escapes \uXXXX)
$taxonomyCode = @'
export interface SubdomainDefinition {
  id: string;
  label: string;
  sampleTopics: string[];
}

export interface DomainDefinition {
  id: string;
  label: string;
  subdomains: SubdomainDefinition[];
}

export const KNOWLEDGE_TAXONOMY: DomainDefinition[] = [
  {
    id: "philosophy-ethics",
    label: "Philosophie & \u00c9thique",
    subdomains: [
      {
        id: "epistemology-knowledge",
        label: "\u00c9pist\u00e9mologie & Connaissance",
        sampleTopics: [
          "Peut-on revendiquer une connaissance objective sans point de vue situ\u00e9 ?",
          "La reproductibilit\u00e9 suffit-elle \u00e0 valider une th\u00e9orie scientifique complexe ?",
        ],
      },
      {
        id: "ethics-bioethics",
        label: "\u00c9thique & Bio\u00e9thique",
        sampleTopics: [
          "Faut-il encadrer strictement l'\u00e9dition g\u00e9n\u00e9tique chez l'embryon humain ?",
          "L'utilitarisme est-il viable face aux droits individuels inali\u00e9nables ?",
        ],
      },
      {
        id: "metaphysics-consciousness",
        label: "M\u00e9taphysique & Conscience",
        sampleTopics: [
          "Un syst\u00e8me artificiel peut-il un jour \u00e9prouver une conscience ph\u00e9nom\u00e9nale ?",
          "Le d\u00e9terminisme physique laisse-t-il une place r\u00e9elle au libre arbitre ?",
        ],
      },
      {
        id: "political-philosophy-justice",
        label: "Philosophie politique & Justice",
        sampleTopics: [
          "L'\u00e9galit\u00e9 des chances exige-t-elle une intervention forte de l'\u00c9tat ?",
          "La d\u00e9sob\u00e9issance civile est-elle l\u00e9gitime dans une d\u00e9mocratie repr\u00e9sentative ?",
        ],
      },
      {
        id: "logic-language",
        label: "Logique & Langage",
        sampleTopics: [
          "Les limites de notre langage bornent-elles vraiment notre pens\u00e9e ?",
          "Le paradoxe de l'intraduisible invalide-t-il l'universalisme des concepts ?",
        ],
      },
    ],
  },
  {
    id: "politics-society",
    label: "Politique, G\u00e9opolitique & Soci\u00e9t\u00e9",
    subdomains: [
      {
        id: "democracy-institutions",
        label: "D\u00e9mocratie & Institutions",
        sampleTopics: [
          "Le tirage au sort citoyen am\u00e9liore-t-il la qualit\u00e9 des d\u00e9cisions publiques ?",
          "La d\u00e9mocratie repr\u00e9sentative est-elle adapt\u00e9e aux d\u00e9cisions \u00e0 long terme ?",
        ],
      },
      {
        id: "economy-social-models",
        label: "\u00c9conomie & Mod\u00e8les sociaux",
        sampleTopics: [
          "Un revenu universel de base renforcerait-il ou affaiblirait-il le travail ?",
          "La croissance du PIB reste-t-elle un indicateur pertinent de progr\u00e8s social ?",
        ],
      },
      {
        id: "geopolitics-international-relations",
        label: "G\u00e9opolitique & Relations internationales",
        sampleTopics: [
          "La multipolarit\u00e9 r\u00e9duit-elle ou augmente-t-elle le risque de conflits majeurs ?",
          "La souverainet\u00e9 technologique prime-t-elle sur le libre-\u00e9change mondial ?",
        ],
      },
      {
        id: "law-civil-liberties",
        label: "Droit & Libert\u00e9s publiques",
        sampleTopics: [
          "O\u00f9 placer la limite entre s\u00e9curit\u00e9 collective et vie priv\u00e9e num\u00e9rique ?",
          "La mod\u00e9ration algorithmique menace-t-elle ou prot\u00e8ge-t-elle la libert\u00e9 d'expression ?",
        ],
      },
      {
        id: "ecological-transition-governance",
        label: "Transition \u00e9cologique & Gouvernance",
        sampleTopics: [
          "La sobri\u00e9t\u00e9 choisie est-elle indispensable malgr\u00e9 les innovations vertes ?",
          "Faut-il instaurer un budget carbone individuel ou sectoriel ?",
        ],
      },
    ],
  },
  {
    id: "exact-sciences",
    label: "Sciences exactes & Math\u00e9matiques",
    subdomains: [
      {
        id: "mathematics-foundations",
        label: "Math\u00e9matiques & Fondements",
        sampleTopics: [
          "Les math\u00e9matiques sont-elles d\u00e9couvertes dans la nature ou invent\u00e9es par l'esprit ?",
          "Les d\u00e9monstrations assist\u00e9es par ordinateur changent-elles la nature de la preuve ?",
        ],
      },
      {
        id: "physics-cosmology",
        label: "Physique & Cosmologie",
        sampleTopics: [
          "L'interpr\u00e9tation d'Everett (mondes multiples) est-elle plus parcimonieuse que Copenhague ?",
          "La recherche d'une th\u00e9orie unifi\u00e9e doit-elle privil\u00e9gier l'\u00e9l\u00e9gance math\u00e9matique ou l'exp\u00e9rience ?",
        ],
      },
      {
        id: "computer-science-algorithms",
        label: "Informatique & Algorithmes",
        sampleTopics: [
          "Les mod\u00e8les fondationnels transforment-ils radicalement le g\u00e9nie logiciel ?",
          "L'opacit\u00e9 des r\u00e9seaux profonds est-elle acceptable dans les syst\u00e8mes critiques ?",
        ],
      },
      {
        id: "biology-evolution",
        label: "Biologie & \u00c9volution",
        sampleTopics: [
          "La synth\u00e8se \u00e9tendue de l'\u00e9volution d\u00e9passe-t-elle le n\u00e9o-darwinisme classique ?",
          "L'\u00e9pig\u00e9n\u00e9tique modifie-t-elle notre compr\u00e9hension de l'h\u00e9r\u00e9dit\u00e9 ?",
        ],
      },
      {
        id: "scientific-method-probabilities",
        label: "M\u00e9thode scientifique & Probabilit\u00e9s",
        sampleTopics: [
          "L'approche bay\u00e9sienne est-elle sup\u00e9rieure aux tests fr\u00e9quentistes en recherche ?",
          "La publication massive de pr\u00e9publications acc\u00e9l\u00e8re-t-elle ou fragilise-t-elle la science ?",
        ],
      },
    ],
  },
  {
    id: "tech-work",
    label: "Technologie & Futur du travail",
    subdomains: [
      {
        id: "ai-alignment",
        label: "IA & Alignement",
        sampleTopics: [
          "L'open-source des mod\u00e8les avanc\u00e9s est-il un acc\u00e9l\u00e9rateur de s\u00e9curit\u00e9 ou un risque ?",
          "Peut-on aligner durablement des syst\u00e8mes plus rapides que le contr\u00f4le humain ?",
        ],
      },
      {
        id: "cybersecurity-sovereignty",
        label: "Cybers\u00e9curit\u00e9 & Souverainet\u00e9",
        sampleTopics: [
          "La d\u00e9pendance aux clouds \u00e9trangers constitue-t-elle une vuln\u00e9rabilit\u00e9 critique ?",
          "Le chiffrement de bout en bout doit-il rester absolu face aux enqu\u00eates judiciaires ?",
        ],
      },
      {
        id: "work-education-automation",
        label: "Travail, \u00c9ducation & Automatisation",
        sampleTopics: [
          "Comment r\u00e9former l'\u00e9valuation scolaire \u00e0 l'\u00e8re des assistants IA ?",
          "L'automatisation cognitive va-t-elle r\u00e9duire ou d\u00e9placer les in\u00e9galit\u00e9s salariales ?",
        ],
      },
      {
        id: "energy-infrastructures",
        label: "\u00c9nergie & Infrastructures",
        sampleTopics: [
          "Le nucl\u00e9aire civil est-il indispensable pour s\u00e9curiser une transition bas-carbone ?",
          "Faut-il limiter la consommation \u00e9lectrique des centres de calcul IA ?",
        ],
      },
    ],
  },
  {
    id: "culture-history-religion",
    label: "Culture, Histoire & Religions",
    subdomains: [
      {
        id: "history-civilizations",
        label: "Histoire & Civilisations",
        sampleTopics: [
          "L'histoire ob\u00e9it-elle \u00e0 des cycles r\u00e9currents ou \u00e0 des ruptures contingentes ?",
          "Peut-on juger les figures historiques avec les crit\u00e8res moraux contemporains ?",
        ],
      },
      {
        id: "religions-secularism-sacred",
        label: "Religions, La\u00efcit\u00e9 & Sacr\u00e9",
        sampleTopics: [
          "Quelle place le fait religieux doit-il occuper dans l'espace public contemporain ?",
          "Le d\u00e9clin des cadres religieux traditionnels laisse-t-il un vide symbolique ?",
        ],
      },
      {
        id: "psychology-cognitive-sciences",
        label: "Psychologie & Sciences cognitives",
        sampleTopics: [
          "Nos biais cognitifs sont-ils avant tout des heuristiques adaptatives ?",
          "L'attention humaine est-elle devenue une ressource rare sous pression constante ?",
        ],
      },
      {
        id: "art-literature-aesthetics",
        label: "Art, Litt\u00e9rature & Esth\u00e9tique",
        sampleTopics: [
          "Une \u0153uvre g\u00e9n\u00e9r\u00e9e avec l'aide d'une IA peut-elle porter une intention artistique ?",
          "La valeur d'une \u0153uvre d\u00e9pend-elle davantage de l'intention de l'auteur ou de la r\u00e9ception ?",
        ],
      },
    ],
  },
];

const LEGACY_DOMAIN_MAP: Record<string, string> = {
  "philosophie & \u00e9thique": "philosophy-ethics",
  "philosophy & ethics": "philosophy-ethics",
  "politique, g\u00e9opolitique & soci\u00e9t\u00e9": "politics-society",
  "politics, geopolitics & society": "politics-society",
  "sciences exactes & math\u00e9matiques": "exact-sciences",
  "exact sciences & mathematics": "exact-sciences",
  "technologie & futur du travail": "tech-work",
  "technology & future of work": "tech-work",
  "culture, histoire & religions": "culture-history-religion",
  "culture, history & religions": "culture-history-religion",
};

const LEGACY_SUBDOMAIN_MAP: Record<string, string> = {
  "\u00e9pist\u00e9mologie & connaissance": "epistemology-knowledge",
  "\u00e9thique & bio\u00e9thique": "ethics-bioethics",
  "m\u00e9taphysique & conscience": "metaphysics-consciousness",
  "philosophie politique & justice": "political-philosophy-justice",
  "logique & langage": "logic-language",
  "d\u00e9mocratie & institutions": "democracy-institutions",
  "\u00e9conomie & mod\u00e8les sociaux": "economy-social-models",
  "g\u00e9opolitique & relations internationales": "geopolitics-international-relations",
  "droit & libert\u00e9s publiques": "law-civil-liberties",
  "transition \u00e9cologique & gouvernance": "ecological-transition-governance",
  "math\u00e9matiques & fondements": "mathematics-foundations",
  "physique & cosmologie": "physics-cosmology",
  "informatique & algorithmes": "computer-science-algorithms",
  "biologie & \u00e9volution": "biology-evolution",
  "m\u00e9thode scientifique & probabilit\u00e9s": "scientific-method-probabilities",
  "ia & alignement": "ai-alignment",
  "cybers\u00e9curit\u00e9 & souverainet\u00e9": "cybersecurity-sovereignty",
  "travail, \u00e9ducation & automatisation": "work-education-automation",
  "\u00e9nergie & infrastructures": "energy-infrastructures",
  "histoire & civilisations": "history-civilizations",
  "religions, la\u00efcit\u00e9 & sacr\u00e9": "religions-secularism-sacred",
  "psychologie & sciences cognitives": "psychology-cognitive-sciences",
  "art, litt\u00e9rature & esth\u00e9tique": "art-literature-aesthetics",
};

export function normalizeDomainId(raw?: string | null): string {
  if (!raw) return KNOWLEDGE_TAXONOMY[0].id;
  const trimmed = raw.trim();
  if (KNOWLEDGE_TAXONOMY.some((d) => d.id === trimmed)) return trimmed;
  const mapped = LEGACY_DOMAIN_MAP[trimmed.toLowerCase()];
  return mapped || KNOWLEDGE_TAXONOMY[0].id;
}

export function normalizeSubdomainId(
  domainId: string,
  raw?: string | null
): string {
  const dom =
    KNOWLEDGE_TAXONOMY.find((d) => d.id === domainId) ?? KNOWLEDGE_TAXONOMY[0];
  if (raw) {
    const trimmed = raw.trim();
    if (dom.subdomains.some((s) => s.id === trimmed)) return trimmed;
    const mapped = LEGACY_SUBDOMAIN_MAP[trimmed.toLowerCase()];
    if (mapped && dom.subdomains.some((s) => s.id === mapped)) return mapped;
  }
  return dom.subdomains[0].id;
}

export function getDomainLabel(domainId?: string | null): string {
  const id = normalizeDomainId(domainId);
  return (
    KNOWLEDGE_TAXONOMY.find((d) => d.id === id)?.label ??
    KNOWLEDGE_TAXONOMY[0].label
  );
}

export function getSubdomainLabel(
  domainId?: string | null,
  subdomainId?: string | null
): string {
  const dId = normalizeDomainId(domainId);
  const dom =
    KNOWLEDGE_TAXONOMY.find((d) => d.id === dId) ?? KNOWLEDGE_TAXONOMY[0];
  const sId = normalizeSubdomainId(dId, subdomainId);
  return (
    dom.subdomains.find((s) => s.id === sId)?.label ?? dom.subdomains[0].label
  );
}

export interface SurpriseConfig {
  domainId: string;
  subdomainId: string;
  topic: string;
  mode: "debate" | "dialogue";
  participantCount: number;
  dialogueTurns: number;
  orchestratorSelectionMode: "auto" | "manual";
  orchestratorModel: string;
  modelSelectionMode: "auto" | "manual";
  selectedModels: string[];
}

function pickRandom<T>(arr: T[]): T {
  return arr[Math.floor(Math.random() * arr.length)];
}

export function buildSurpriseConfig(
  geminiModels: string[],
  openrouterModels: string[]
): SurpriseConfig {
  const domainObj = pickRandom(KNOWLEDGE_TAXONOMY);
  const subdomainObj = pickRandom(domainObj.subdomains);
  const topicPool =
    subdomainObj.sampleTopics.length > 0
      ? subdomainObj.sampleTopics
      : [`Quels sont les enjeux majeurs de "${subdomainObj.label}" aujourd'hui ?`];
  const topic = pickRandom(topicPool);

  const mode: "debate" | "dialogue" = Math.random() < 0.5 ? "dialogue" : "debate";
  const participantCount = mode === "dialogue" ? 2 : pickRandom([2, 3, 4]);
  const dialogueTurns = pickRandom([2, 3]);

  const orchCandidates = [
    ...geminiModels.map((m) => `google:${m}`),
    ...openrouterModels.map((m) => `openrouter:${m}`),
  ];

  const useManualOrch = orchCandidates.length > 0 && Math.random() < 0.65;
  const orchestratorModel = useManualOrch ? pickRandom(orchCandidates) : "";

  const shuffledParticipants = [...openrouterModels].sort(
    () => Math.random() - 0.5
  );
  const useManualParticipants =
    shuffledParticipants.length >= participantCount && Math.random() < 0.7;

  const selectedModels = useManualParticipants
    ? Array.from(
        { length: 5 },
        (_, idx) => shuffledParticipants[idx % shuffledParticipants.length]
      )
    : [];

  return {
    domainId: domainObj.id,
    subdomainId: subdomainObj.id,
    topic,
    mode,
    participantCount,
    dialogueTurns,
    orchestratorSelectionMode: useManualOrch ? "manual" : "auto",
    orchestratorModel,
    modelSelectionMode: useManualParticipants ? "manual" : "auto",
    selectedModels,
  };
}
'@

# 2. src/app/api/evaluations/route.ts
$evaluationsRouteCode = @'
import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";

export async function GET(req: Request) {
  try {
    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace(/^Bearer\s+/i, "").trim();
    if (!token) {
      return NextResponse.json(
        { error: "Non authentifi\u00e9." },
        { status: 401 }
      );
    }

    const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
    const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    if (!url || !anonKey) {
      return NextResponse.json(
        { error: "Configuration Supabase manquante." },
        { status: 500 }
      );
    }

    const supabase = createClient(url, anonKey, {
      global: { headers: { Authorization: `Bearer ${token}` } },
    });

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const { searchParams } = new URL(req.url);
    const domainId = searchParams.get("domainId")?.trim() || "";
    const subdomainId = searchParams.get("subdomainId")?.trim() || "";
    const modeFilter = searchParams.get("mode")?.trim() || "";
    const orchestratorFilter = searchParams.get("orchestrator")?.trim() || "";

    let query = supabase
      .from("debate_evaluations")
      .select(
        "id, debate_id, domain_id, subdomain_id, mode, orchestrator_model, participant_model, participant_label, persuasion_score, is_winner, judge_rationale, created_at"
      )
      .order("created_at", { ascending: false })
      .limit(2000);

    if (domainId && domainId !== "all") {
      query = query.eq("domain_id", domainId);
    }
    if (subdomainId && subdomainId !== "all") {
      query = query.eq("subdomain_id", subdomainId);
    }
    if (modeFilter === "debate" || modeFilter === "dialogue") {
      query = query.eq("mode", modeFilter);
    }
    if (orchestratorFilter && orchestratorFilter !== "all") {
      query = query.eq("orchestrator_model", orchestratorFilter);
    }

    const { data, error } = await query;

    if (error) {
      return NextResponse.json(
        {
          error: `Lecture des \u00e9valuations impossible : ${error.message}`,
        },
        { status: 500 }
      );
    }

    return NextResponse.json({ evaluations: data ?? [] });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur serveur.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
'@

# 3. src/app/api/debate/route.ts
$debateRouteCode = @'
import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { GoogleGenAI } from "@google/genai";
import OpenAI from "openai";
import { decryptSecret } from "@/lib/crypto";
import { normalizeDomainId, normalizeSubdomainId } from "@/lib/taxonomy";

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
      reject(new Error(`Timeout (${Math.round(safeMs / 1000)}s) \u2014 ${label}`));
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

function parseJudgeEvaluations(
  rawText: string,
  contributions: EvaluationContribution[]
): Map<number, ParsedJudgeScore> {
  const result = new Map<number, ParsedJudgeScore>();
  const cleaned = rawText
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/```$/i, "")
    .trim();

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
                  : "\u00c9valuation de la force argumentative par l'orchestrateur.",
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
          "Score estim\u00e9 par l'orchestrateur sur la clart\u00e9 et la structuration des arguments.",
      });
    }
  }

  return result;
}

async function discoverLiveGeminiModels(ai: GoogleGenAI): Promise<string[]> {
  try {
    const discovered: string[] = [];
    const pager = await ai.models.list({ config: { pageSize: 100 } });
    for await (const m of pager) {
      const rawName = typeof m.name === "string" ? m.name : "";
      const cleanId = rawName.replace(/^models\//, "").trim();
      const actions = Array.isArray(m.supportedActions) ? m.supportedActions : [];
      const supportsGen =
        actions.length === 0 || actions.includes("generateContent");
      if (cleanId && supportsGen && !discovered.includes(cleanId)) {
        discovered.push(cleanId);
      }
    }
    return discovered;
  } catch {
    return [];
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

export async function POST(req: Request) {
  try {
    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace("Bearer ", "");
    if (!token) {
      return NextResponse.json(
        { error: "Non authentifi\u00e9." },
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
      domain: legacyDomain,
      subdomain: legacySubdomain,
      mode,
      geminiKey: rawGeminiKey,
      openrouterKey: rawOpenRouterKey,
      participantCount,
      orchestratorSelectionMode,
      orchestratorModel,
      modelSelectionMode,
      selectedModels,
      orchestratorTimeoutMs,
      participantTimeoutMs,
      payload,
    } = body;

    if (step === "load") {
      if (!debateId) {
        return NextResponse.json({ error: "debateId manquant." }, { status: 400 });
      }
      const { data: debate, error: debateErr } = await supabase
        .from("debates")
        .select(
          "id, topic, domain_id, subdomain_id, orchestrator_model, mode, status, consensus_summary, created_at"
        )
        .eq("id", debateId)
        .single();

      if (debateErr || !debate) {
        return NextResponse.json(
          { error: "D\u00e9bat introuvable ou acc\u00e8s refus\u00e9." },
          { status: 404 }
        );
      }

      const { data: messages, error: msgErr } = await supabase
        .from("debate_messages")
        .select("id, round_number, speaker_role, model_used, content, created_at")
        .eq("debate_id", debateId)
        .order("created_at", { ascending: true })
        .order("id", { ascending: true });

      if (msgErr) {
        return NextResponse.json(
          { error: "Impossible de charger les messages du d\u00e9bat." },
          { status: 500 }
        );
      }

      const { data: evaluations } = await supabase
        .from("debate_evaluations")
        .select(
          "id, participant_model, participant_label, persuasion_score, is_winner, judge_rationale, orchestrator_model"
        )
        .eq("debate_id", debateId)
        .order("persuasion_score", { ascending: false });

      return NextResponse.json({
        debate,
        messages: messages ?? [],
        evaluations: evaluations ?? [],
      });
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
        { error: "Les cl\u00e9s Gemini et OpenRouter sont requises." },
        { status: 400 }
      );
    }

    const isDialogueMode = mode === "dialogue";
    const count = isDialogueMode
      ? 2
      : Math.min(5, Math.max(2, Number(participantCount) || 2));
    const orchTimeout = Number(orchestratorTimeoutMs) || 25000;
    const partTimeout = Number(participantTimeoutMs) || 25000;
    const topicRef = String(topic || payload?.topic || "").trim();
    const resolvedDomainId = normalizeDomainId(rawDomainId || legacyDomain);
    const resolvedSubdomainId = normalizeSubdomainId(
      resolvedDomainId,
      rawSubdomainId || legacySubdomain
    );
    const isManual = modelSelectionMode === "manual";
    const isManualOrch =
      orchestratorSelectionMode === "manual" &&
      typeof orchestratorModel === "string" &&
      orchestratorModel.trim().length > 0;

    const langRule =
      "CRITICAL LANGUAGE RULE: Write your entire response strictly in the exact same language as the user's topic / problem statement. Never switch languages.";

    const liveFreePool = isManual
      ? []
      : await discoverLiveOpenRouterFreeModels(openrouterKey, count);

    const resolvedModels: string[] =
      isManual && Array.isArray(selectedModels)
        ? Array.from({ length: count }, (_, i) =>
            typeof selectedModels[i] === "string" && selectedModels[i].trim()
              ? selectedModels[i].trim()
              : "openrouter/free"
          )
        : Array.from(
            { length: count },
            (_, i) => liveFreePool[i % liveFreePool.length] || "openrouter/free"
          );

    const activeParticipants = Array.from({ length: count }, (_, idx) => ({
      id: resolvedModels[idx] || "openrouter/free",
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
              notice: `L'orchestrateur s\u00e9lectionn\u00e9 (${gModel}) a rencontr\u00e9 une erreur : ${msg}`,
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
              notice: `L'orchestrateur s\u00e9lectionn\u00e9 (${orModel}) a rencontr\u00e9 une erreur : ${msg}`,
            };
          }
        }
      }

      const geminiModels = await getGeminiModels();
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
            model: "openrouter/free",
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
                ? "Aucun mod\u00e8le Gemini d\u00e9tect\u00e9 dynamiquement : bascule de l'orchestrateur sur OpenRouter (openrouter/free)."
                : `Gemini indisponible (${lastGeminiErr || "erreur"}) : bascule de l'orchestrateur sur OpenRouter (openrouter/free).`,
          };
        }
      } catch (err) {
        if (isRateLimitError(err)) {
          const fallbackTxt =
            "Limite quotidienne des mod\u00e8les gratuits OpenRouter atteinte (429 free-models-per-day).";
          return {
            text: fallbackTxt,
            modelUsed: "limite-429",
            tokensUsed: estimateTokens(prompt, fallbackTxt),
            notice:
              "Limite quotidienne OpenRouter atteinte (429 free-models-per-day). Ajoutez 10 cr\u00e9dits sur https://openrouter.ai/settings/credits pour d\u00e9bloquer 1000 requ\u00eates/jour.",
          };
        }
      }

      const failTxt = "Aucun moteur d'orchestration n'a pu r\u00e9pondre dans le d\u00e9lai imparti.";
      return {
        text: failTxt,
        modelUsed: "indisponible",
        tokensUsed: estimateTokens(prompt, failTxt),
        notice:
          "Orchestration en \u00e9chec : v\u00e9rifiez vos cl\u00e9s/quotas ou augmentez le timeout de l'orchestrateur.",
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
              err instanceof Error ? err.message : "Erreur d'appel au mod\u00e8le";
            const errText = `[${model}] ${msg}`;
            return {
              modelUsed: model,
              text: errText,
              tokensUsed: estimateTokens(`${systemPrompt}\n${userMessage}`, errText),
              notice: isRateLimitError(err)
                ? `Limite quotidienne OpenRouter atteinte (429 free-models-per-day) pour ${model}. Ajoutez 10 cr\u00e9dits sur https://openrouter.ai/settings/credits pour d\u00e9bloquer 1000 requ\u00eates/jour.`
                : undefined,
            };
          }
        }
      }

      if (hitDailyLimit) {
        const geminiModels = await getGeminiModels();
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
          "Limite quotidienne des mod\u00e8les gratuits OpenRouter atteinte (429 free-models-per-day).";
        return {
          modelUsed: preferredModel || "limite-429",
          text: limTxt,
          tokensUsed: estimateTokens(`${systemPrompt}\n${userMessage}`, limTxt),
          notice:
            "Limite quotidienne OpenRouter atteinte (429 free-models-per-day). Ajoutez 10 cr\u00e9dits sur https://openrouter.ai/settings/credits pour d\u00e9bloquer 1000 requ\u00eates/jour.",
        };
      }

      const noReplyTxt = "Aucun mod\u00e8le gratuit n'a r\u00e9pondu dans le d\u00e9lai imparti.";
      return {
        modelUsed: preferredModel || "indisponible",
        text: noReplyTxt,
        tokensUsed: estimateTokens(`${systemPrompt}\n${userMessage}`, noReplyTxt),
      };
    }

    if (step === "create") {
      if (!topicRef) {
        return NextResponse.json({ error: "Sujet manquant." }, { status: 400 });
      }
      const { data: debate, error } = await supabase
        .from("debates")
        .insert({
          user_id: user.id,
          topic: topicRef,
          domain_id: resolvedDomainId,
          subdomain_id: resolvedSubdomainId,
          orchestrator_model: isManualOrch ? orchestratorModel.trim() : "auto",
          mode: isDialogueMode ? "dialogue" : "debate",
          status: "in_progress",
        })
        .select()
        .single();

      if (error || !debate) {
        return NextResponse.json(
          { error: `Cr\u00e9ation impossible : ${error?.message ?? "erreur inconnue"}` },
          { status: 500 }
        );
      }
      return NextResponse.json({ debateId: debate.id });
    }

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
      await supabase
        .from("debates")
        .update({ orchestrator_model: orchRes.modelUsed })
        .eq("id", debateId);

      return NextResponse.json({
        framing: orchRes.text,
        orchestratorModelUsed: orchRes.modelUsed,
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

      const sys = `${langRule}
You are ${p.label} in a live AI dialogue. ${p.angle}
STRICT CONSTRAINT: Reply in AT MOST 2 SHORT SENTENCES. Direct, incisive, conversational, no bullet points or preambles.`;

      const msg = `Theme: "${topicRef}"\nFraming: ${framing}\nConversation so far:\n${historyStr || "(Opening reply)"}\nYour reply (strictly max 2 short sentences):`;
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
            rationale: "\u00c9valuation argumentative de l'orchestrateur.",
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

        if (!evalInsertErr) {
          for (const r of rowsToInsert) {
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
              isWinner: r.is_winner,
              judgeRationale: r.judge_rationale ?? "",
            });
          }
        }
      }

      await supabase
        .from("debates")
        .update({
          status: "completed",
          consensus_summary: orchRes.text,
          orchestrator_model: orchRes.modelUsed,
        })
        .eq("id", debateId);

      return NextResponse.json({
        summary: orchRes.text,
        orchestratorModelUsed: orchRes.modelUsed,
        evaluations: savedEvaluations,
        tokensUsed: orchRes.tokensUsed + totalEvalTokens,
        notice: combinedNotice,
      });
    }

    return NextResponse.json({ error: "\u00c9tape inconnue." }, { status: 400 });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur interne.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
'@

# 4. src/app/hall-of-fame/page.tsx
$hallOfFameCode = @'
"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import {
  KNOWLEDGE_TAXONOMY,
  getDomainLabel,
  getSubdomainLabel,
} from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";

interface EvaluationRow {
  id: string;
  debate_id: string;
  domain_id: string;
  subdomain_id: string;
  mode: "debate" | "dialogue";
  orchestrator_model: string;
  participant_model: string;
  participant_label: string;
  persuasion_score: number;
  is_winner: boolean;
  judge_rationale: string | null;
  created_at: string;
}

interface ModelLeaderboardStats {
  model: string;
  participations: number;
  wins: number;
  losses: number;
  winRate: number;
  avgScore: number;
  representativeScore: number;
  topDomain: string;
}

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());

  const [loading, setLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [evaluations, setEvaluations] = useState<EvaluationRow[]>([]);

  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [selectedMode, setSelectedMode] = useState<string>("all");
  const [selectedOrchestrator, setSelectedOrchestrator] = useState<string>("all");

  const [modelA, setModelA] = useState<string>("");
  const [modelB, setModelB] = useState<string>("");

  const availableSubdomains = useMemo(() => {
    if (selectedDomain === "all") {
      return KNOWLEDGE_TAXONOMY.flatMap((d) => d.subdomains);
    }
    return (
      KNOWLEDGE_TAXONOMY.find((d) => d.id === selectedDomain)?.subdomains ?? []
    );
  }, [selectedDomain]);

  const loadEvaluations = useCallback(async () => {
    setLoading(true);
    setErrorMsg(null);
    try {
      const { data: sessionData } = await supabase.auth.getSession();
      const accessToken = sessionData.session?.access_token;
      if (!accessToken) {
        setErrorMsg("Session expir\u00e9e ou non authentifi\u00e9e.");
        setLoading(false);
        return;
      }

      const params = new URLSearchParams();
      if (selectedDomain !== "all") params.set("domainId", selectedDomain);
      if (selectedSubdomain !== "all") params.set("subdomainId", selectedSubdomain);
      if (selectedMode !== "all") params.set("mode", selectedMode);
      if (selectedOrchestrator !== "all") {
        params.set("orchestrator", selectedOrchestrator);
      }

      const res = await fetch(`/api/evaluations?${params.toString()}`, {
        headers: { Authorization: `Bearer ${accessToken}` },
        cache: "no-store",
      });
      const json = await res.json();
      if (!res.ok) {
        setErrorMsg(json.error || "Impossible de charger le Hall of Fame.");
        setLoading(false);
        return;
      }

      const rows: EvaluationRow[] = Array.isArray(json.evaluations)
        ? json.evaluations.map((r: EvaluationRow) => ({
            ...r,
            persuasion_score: Number(r.persuasion_score) || 0,
          }))
        : [];
      setEvaluations(rows);

      const distinctModels = Array.from(
        new Set(rows.map((r) => r.participant_model).filter(Boolean))
      );
      if (distinctModels.length > 0) {
        setModelA((prev) =>
          prev && distinctModels.includes(prev) ? prev : distinctModels[0]
        );
        setModelB((prev) =>
          prev && distinctModels.includes(prev)
            ? prev
            : distinctModels[1] || distinctModels[0]
        );
      }
    } catch (err: unknown) {
      setErrorMsg(err instanceof Error ? err.message : "Erreur r\u00e9seau.");
    } finally {
      setLoading(false);
    }
  }, [
    supabase,
    selectedDomain,
    selectedSubdomain,
    selectedMode,
    selectedOrchestrator,
  ]);

  useEffect(() => {
    loadEvaluations();
  }, [loadEvaluations]);

  const orchestratorOptions = useMemo(() => {
    return Array.from(
      new Set(evaluations.map((e) => e.orchestrator_model).filter(Boolean))
    );
  }, [evaluations]);

  const leaderboard = useMemo<ModelLeaderboardStats[]>(() => {
    const grouped = new Map<
      string,
      {
        scores: number[];
        wins: number;
        domainCounts: Map<string, number>;
      }
    >();

    for (const row of evaluations) {
      const m = row.participant_model || "inconnu";
      const cur = grouped.get(m) ?? {
        scores: [],
        wins: 0,
        domainCounts: new Map<string, number>(),
      };
      cur.scores.push(row.persuasion_score);
      if (row.is_winner) cur.wins += 1;
      cur.domainCounts.set(
        row.domain_id,
        (cur.domainCounts.get(row.domain_id) ?? 0) + 1
      );
      grouped.set(m, cur);
    }

    const priorMean = 65;
    const priorWeight = 3;

    const list: ModelLeaderboardStats[] = Array.from(grouped.entries()).map(
      ([model, info]) => {
        const participations = info.scores.length;
        const wins = info.wins;
        const losses = Math.max(0, participations - wins);
        const sum = info.scores.reduce((a, b) => a + b, 0);
        const avgScore = participations > 0 ? sum / participations : 0;
        const representativeScore =
          (sum + priorWeight * priorMean) / (participations + priorWeight);
        const winRate = participations > 0 ? (wins / participations) * 100 : 0;

        let topDomId = "";
        let topDomCount = 0;
        for (const [dId, cnt] of info.domainCounts.entries()) {
          if (cnt > topDomCount) {
            topDomCount = cnt;
            topDomId = dId;
          }
        }

        return {
          model,
          participations,
          wins,
          losses,
          winRate: Math.round(winRate * 10) / 10,
          avgScore: Math.round(avgScore * 100) / 100,
          representativeScore: Math.round(representativeScore * 100) / 100,
          topDomain: topDomId ? getDomainLabel(topDomId) : "\u2014",
        };
      }
    );

    return list.sort(
      (a, b) =>
        b.representativeScore - a.representativeScore ||
        b.avgScore - a.avgScore ||
        b.wins - a.wins
    );
  }, [evaluations]);

  const headToHead = useMemo(() => {
    if (!modelA || !modelB) return null;

    const byDebate = new Map<string, EvaluationRow[]>();
    for (const row of evaluations) {
      const list = byDebate.get(row.debate_id) ?? [];
      list.push(row);
      byDebate.set(row.debate_id, list);
    }

    let sharedDebates = 0;
    let aHigher = 0;
    let bHigher = 0;
    let ties = 0;

    for (const rows of byDebate.values()) {
      const rowA = rows.find((r) => r.participant_model === modelA);
      const rowB = rows.find((r) => r.participant_model === modelB);
      if (rowA && rowB) {
        sharedDebates += 1;
        if (rowA.persuasion_score > rowB.persuasion_score) aHigher += 1;
        else if (rowB.persuasion_score > rowA.persuasion_score) bHigher += 1;
        else ties += 1;
      }
    }

    const statsA = leaderboard.find((l) => l.model === modelA);
    const statsB = leaderboard.find((l) => l.model === modelB);

    return {
      sharedDebates,
      aHigher,
      bHigher,
      ties,
      avgA: statsA?.avgScore ?? 0,
      avgB: statsB?.avgScore ?? 0,
    };
  }, [evaluations, leaderboard, modelA, modelB]);

  const orchestratorBreakdown = useMemo(() => {
    const map = new Map<
      string,
      { count: number; sum: number; winnerCount: number }
    >();
    for (const row of evaluations) {
      const orch = row.orchestrator_model || "auto";
      const cur = map.get(orch) ?? { count: 0, sum: 0, winnerCount: 0 };
      cur.count += 1;
      cur.sum += row.persuasion_score;
      if (row.is_winner) cur.winnerCount += 1;
      map.set(orch, cur);
    }

    return Array.from(map.entries())
      .map(([orch, info]) => ({
        orchestrator: orch,
        evaluationsCount: info.count,
        avgGivenScore:
          info.count > 0 ? Math.round((info.sum / info.count) * 100) / 100 : 0,
        winnersRecorded: info.winnerCount,
      }))
      .sort((a, b) => b.evaluationsCount - a.evaluationsCount);
  }, [evaluations]);

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-6xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">
              Hall of Fame \u2014 Force de persuasion
            </h1>
            <p className="text-sm text-slate-400">
              Classement objectif bas\u00e9 sur la force argumentative \u00e9valu\u00e9e par l&apos;orchestrateur (0\u2013100)
            </p>
          </div>
          <div className="flex items-center gap-3">
            <Link
              className="rounded-lg border border-indigo-700/60 bg-indigo-950/60 px-3.5 py-1.5 text-sm text-indigo-300 hover:bg-indigo-900/60 transition"
              href="/profil"
            >
              Profil
            </Link>
            <Link
              className="rounded-lg border border-slate-700 bg-slate-900/90 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-800 transition"
              href="/"
            >
              Retour \u00e0 l&apos;ar\u00e8ne
            </Link>
          </div>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-sm font-semibold text-slate-200">
              Filtres dynamiques
            </h2>
            <span className="text-xs text-slate-400">
              {evaluations.length} \u00e9valuation(s) retenue(s)
            </span>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
            <div>
              <label className="block text-xs text-slate-400 mb-1">Domaine</label>
              <select
                value={selectedDomain}
                onChange={(e) => {
                  setSelectedDomain(e.target.value);
                  setSelectedSubdomain("all");
                }}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les domaines</option>
                {KNOWLEDGE_TAXONOMY.map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">
                Sous-domaine
              </label>
              <select
                value={selectedSubdomain}
                onChange={(e) => setSelectedSubdomain(e.target.value)}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les sous-domaines</option>
                {availableSubdomains.map((sub) => (
                  <option key={sub.id} value={sub.id}>
                    {sub.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">Format</label>
              <select
                value={selectedMode}
                onChange={(e) => setSelectedMode(e.target.value)}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">D\u00e9bat &amp; Duel</option>
                <option value="debate">D\u00e9bat multi-perspectives</option>
                <option value="dialogue">Duel (dialogue)</option>
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">
                Orchestrateur juge
              </label>
              <select
                value={selectedOrchestrator}
                onChange={(e) => setSelectedOrchestrator(e.target.value)}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les orchestrateurs</option>
                {orchestratorOptions.map((orch) => (
                  <option key={orch} value={orch}>
                    {orch}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </section>

        {errorMsg && (
          <p className="text-sm text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
            {errorMsg}
          </p>
        )}

        {loading ? (
          <div className="rounded-xl border border-slate-800 bg-slate-900/90 p-8 text-center text-sm text-slate-400">
            Chargement des statistiques...
          </div>
        ) : (
          <>
            <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <h2 className="text-base font-semibold">
                  Classement g\u00e9n\u00e9ral des mod\u00e8les
                </h2>
                <span className="text-xs text-slate-400">
                  Score repr\u00e9sentatif = moyenne bay\u00e9sienne pond\u00e9r\u00e9e par le volume de participations
                </span>
              </div>

              {leaderboard.length === 0 ? (
                <p className="text-xs text-slate-400">
                  Aucune \u00e9valuation enregistr\u00e9e pour ces crit\u00e8res. Lancez un d\u00e9bat ou un duel pour alimenter le Hall of Fame.
                </p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-left border-collapse text-xs">
                    <thead>
                      <tr className="border-b border-slate-800 text-slate-400">
                        <th className="py-2.5 px-2">#</th>
                        <th className="py-2.5 px-2">Mod\u00e8le participant</th>
                        <th className="py-2.5 px-2">Score repr\u00e9sentatif</th>
                        <th className="py-2.5 px-2">Score moyen</th>
                        <th className="py-2.5 px-2">Participations</th>
                        <th className="py-2.5 px-2">Victoires / D\u00e9faites</th>
                        <th className="py-2.5 px-2">% Victoires</th>
                        <th className="py-2.5 px-2">Domaine dominant</th>
                      </tr>
                    </thead>
                    <tbody>
                      {leaderboard.map((item, idx) => (
                        <tr
                          key={item.model}
                          className="border-b border-slate-800/60 hover:bg-slate-800/30"
                        >
                          <td className="py-2.5 px-2 font-semibold text-indigo-300">
                            {idx + 1}
                          </td>
                          <td className="py-2.5 px-2 font-mono text-emerald-300 break-all">
                            {item.model}
                          </td>
                          <td className="py-2.5 px-2 font-semibold text-amber-300">
                            {item.representativeScore.toFixed(1)} / 100
                          </td>
                          <td className="py-2.5 px-2 text-slate-200">
                            {item.avgScore.toFixed(1)} / 100
                          </td>
                          <td className="py-2.5 px-2 text-slate-300">
                            {item.participations}
                          </td>
                          <td className="py-2.5 px-2 text-slate-300">
                            {item.wins}V / {item.losses}D
                          </td>
                          <td className="py-2.5 px-2 text-slate-300">
                            {item.winRate.toFixed(1)}%
                          </td>
                          <td className="py-2.5 px-2 text-slate-400">
                            {item.topDomain}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>

            <section className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
                <h2 className="text-base font-semibold">
                  Comparateur t\u00eate-\u00e0-t\u00eate (Face-\u00e0-face)
                </h2>
                {leaderboard.length < 1 ? (
                  <p className="text-xs text-slate-400">
                    Donn\u00e9es insuffisantes pour comparer deux mod\u00e8les.
                  </p>
                ) : (
                  <>
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                      <div>
                        <label className="block text-xs text-slate-400 mb-1">
                          Mod\u00e8le A
                        </label>
                        <select
                          value={modelA}
                          onChange={(e) => setModelA(e.target.value)}
                          className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
                        >
                          {leaderboard.map((m) => (
                            <option key={m.model} value={m.model}>
                              {m.model}
                            </option>
                          ))}
                        </select>
                      </div>
                      <div>
                        <label className="block text-xs text-slate-400 mb-1">
                          Mod\u00e8le B
                        </label>
                        <select
                          value={modelB}
                          onChange={(e) => setModelB(e.target.value)}
                          className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
                        >
                          {leaderboard.map((m) => (
                            <option key={m.model} value={m.model}>
                              {m.model}
                            </option>
                          ))}
                        </select>
                      </div>
                    </div>

                    {headToHead && (
                      <div className="rounded-lg border border-slate-800 bg-slate-950/90 p-4 space-y-2 text-xs">
                        <p className="text-slate-300">
                          D\u00e9bats / duels partag\u00e9s :{" "}
                          <strong className="text-indigo-300">
                            {headToHead.sharedDebates}
                          </strong>
                        </p>
                        <p className="text-slate-300">
                          Sup\u00e9riorit\u00e9 directe sur les matchs communs :{" "}
                          <strong className="text-emerald-400">
                            {headToHead.aHigher}
                          </strong>{" "}
                          pour Mod\u00e8le A \u00b7{" "}
                          <strong className="text-amber-300">
                            {headToHead.bHigher}
                          </strong>{" "}
                          pour Mod\u00e8le B \u00b7{" "}
                          <span className="text-slate-400">
                            {headToHead.ties} \u00e9galit\u00e9(s)
                          </span>
                        </p>
                        <p className="text-slate-400">
                          Score moyen global (filtre actif) :{" "}
                          <span className="text-slate-200">
                            {headToHead.avgA.toFixed(1)}
                          </span>{" "}
                          vs{" "}
                          <span className="text-slate-200">
                            {headToHead.avgB.toFixed(1)}
                          </span>
                        </p>
                      </div>
                    )}
                  </>
                )}
              </div>

              <div className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
                <h2 className="text-base font-semibold">
                  Synth\u00e8se par LLM orchestrateur
                </h2>
                {orchestratorBreakdown.length === 0 ? (
                  <p className="text-xs text-slate-400">
                    Aucune donn\u00e9e d&apos;orchestrateur disponible.
                  </p>
                ) : (
                  <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse text-xs">
                      <thead>
                        <tr className="border-b border-slate-800 text-slate-400">
                          <th className="py-2 px-2">Orchestrateur</th>
                          <th className="py-2 px-2">Notes \u00e9mises</th>
                          <th className="py-2 px-2">Moyenne attribu\u00e9e</th>
                        </tr>
                      </thead>
                      <tbody>
                        {orchestratorBreakdown.map((o) => (
                          <tr
                            key={o.orchestrator}
                            className="border-b border-slate-800/60"
                          >
                            <td className="py-2 px-2 font-mono text-indigo-300 break-all">
                              {o.orchestrator}
                            </td>
                            <td className="py-2 px-2 text-slate-300">
                              {o.evaluationsCount}
                            </td>
                            <td className="py-2 px-2 text-slate-200">
                              {o.avgGivenScore.toFixed(1)} / 100
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            </section>

            <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3">
              <h2 className="text-base font-semibold">
                Derni\u00e8res \u00e9valuations enregistr\u00e9es
              </h2>
              <div className="space-y-2">
                {evaluations.slice(0, 20).map((ev) => (
                  <div
                    key={ev.id}
                    className="rounded-lg border border-slate-800 bg-slate-950/90 p-3 text-xs flex flex-wrap items-center justify-between gap-3"
                  >
                    <div className="space-y-1">
                      <p className="font-mono text-emerald-300">
                        {ev.participant_model}{" "}
                        {ev.is_winner && (
                          <span className="ml-1.5 rounded bg-amber-500/20 border border-amber-500/50 px-1.5 py-0.5 text-[10px] font-sans text-amber-300">
                            Meilleure persuasion
                          </span>
                        )}
                      </p>
                      <p className="text-slate-400">
                        {getDomainLabel(ev.domain_id)} \u00b7{" "}
                        {getSubdomainLabel(ev.domain_id, ev.subdomain_id)} \u00b7 Juge :{" "}
                        <span className="font-mono text-slate-300">
                          {ev.orchestrator_model}
                        </span>
                      </p>
                      {ev.judge_rationale && (
                        <p className="text-slate-300 italic">
                          \u00ab {ev.judge_rationale} \u00bb
                        </p>
                      )}
                    </div>
                    <div className="text-right">
                      <span className="text-sm font-semibold text-amber-300">
                        {Number(ev.persuasion_score).toFixed(1)} / 100
                      </span>
                    </div>
                  </div>
                ))}
              </div>
            </section>
          </>
        )}
      </div>
    </main>
  );
}
'@

# 5. src/app/page.tsx
$homePageCode = @'
"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import {
  KNOWLEDGE_TAXONOMY,
  buildSurpriseConfig,
  getDomainLabel,
  getSubdomainLabel,
  normalizeDomainId,
  normalizeSubdomainId,
} from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";
import type { User } from "@supabase/supabase-js";

interface DebateRecord {
  id: string;
  topic: string;
  domain_id?: string | null;
  subdomain_id?: string | null;
  orchestrator_model?: string | null;
  mode?: "debate" | "dialogue";
  status: string;
  consensus_summary: string | null;
  created_at: string;
}

interface ParticipantCard {
  index: number;
  label: string;
  modelUsed: string;
  turn1: string | null;
  turn1Tokens: number | null;
  turn2: string | null;
  turn2Tokens: number | null;
  persuasionScore: number | null;
  isWinner: boolean;
  judgeRationale: string | null;
  loading: boolean;
}

interface DialogueEntry {
  id: string;
  round: number;
  participantIndex: number;
  speaker: string;
  modelUsed: string;
  text: string;
  tokensUsed: number;
}

interface StoredMessage {
  id: string;
  round_number: number;
  speaker_role: string;
  model_used: string;
  content: string;
}

interface EvaluationResultItem {
  participantIndex?: number;
  participant_model: string;
  participant_label?: string;
  participantLabel?: string;
  persuasion_score?: number;
  persuasionScore?: number;
  is_winner?: boolean;
  isWinner?: boolean;
  judge_rationale?: string | null;
  judgeRationale?: string | null;
}

export default function HomePage() {
  const [supabase] = useState(() => createClient());

  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const t = UI_TEXT[uiLang];

  const [user, setUser] = useState<User | null>(null);
  const [loadingAuth, setLoadingAuth] = useState(true);

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [authMessage, setAuthMessage] = useState<string | null>(null);
  const [showForgotPassword, setShowForgotPassword] = useState(false);
  const [resetEmail, setResetEmail] = useState("");
  const [sendingReset, setSendingReset] = useState(false);

  const [geminiKey, setGeminiKey] = useState("");
  const [openrouterKey, setOpenrouterKey] = useState("");

  const [tokenBudget, setTokenBudget] = useState<number>(100000);
  const [tokensUsed, setTokensUsed] = useState<number>(0);

  const initialDomain = KNOWLEDGE_TAXONOMY[0];
  const [domainId, setDomainId] = useState<string>(initialDomain.id);
  const [subdomainId, setSubdomainId] = useState<string>(
    initialDomain.subdomains[0].id
  );

  const [mode, setMode] = useState<"debate" | "dialogue">("debate");
  const [participantCount, setParticipantCount] = useState<number>(3);
  const [challengeCount, setChallengeCount] = useState<number>(1);
  const [dialogueTurns, setDialogueTurns] = useState<number>(2);

  const [availableGeminiModels, setAvailableGeminiModels] = useState<string[]>([]);
  const [availableOpenRouterModels, setAvailableOpenRouterModels] = useState<string[]>([]);
  const [loadingModels, setLoadingModels] = useState(false);

  const [orchestratorSelectionMode, setOrchestratorSelectionMode] = useState<"auto" | "manual">("auto");
  const [orchestratorModel, setOrchestratorModel] = useState<string>("");

  const [modelSelectionMode, setModelSelectionMode] = useState<"auto" | "manual">("auto");
  const [selectedModels, setSelectedModels] = useState<string[]>([]);
  const [orchestratorTimeoutMs, setOrchestratorTimeoutMs] = useState<number>(25000);
  const [participantTimeoutMs, setParticipantTimeoutMs] = useState<number>(25000);

  const [topic, setTopic] = useState("");
  const [running, setRunning] = useState(false);
  const [progressLabel, setProgressLabel] = useState<string | null>(null);
  const [engineNotice, setEngineNotice] = useState<string | null>(null);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const [activeDebateId, setActiveDebateId] = useState<string | null>(null);
  const [framing, setFraming] = useState<string | null>(null);
  const [framingTokens, setFramingTokens] = useState<number | null>(null);
  const [participants, setParticipants] = useState<ParticipantCard[]>([]);
  const [dialogueEntries, setDialogueEntries] = useState<DialogueEntry[]>([]);
  const [dialogueEvaluations, setDialogueEvaluations] = useState<
    Array<{
      model: string;
      score: number;
      isWinner: boolean;
      rationale: string;
    }>
  >([]);
  const [followUp, setFollowUp] = useState<string | null>(null);
  const [followUpTokens, setFollowUpTokens] = useState<number | null>(null);
  const [summary, setSummary] = useState<string | null>(null);
  const [summaryTokens, setSummaryTokens] = useState<number | null>(null);

  const [history, setHistory] = useState<DebateRecord[]>([]);

  const currentDomainDef =
    KNOWLEDGE_TAXONOMY.find((d) => d.id === domainId) ?? KNOWLEDGE_TAXONOMY[0];

  function handleDomainChange(nextDomainId: string) {
    setDomainId(nextDomainId);
    const nextSub = normalizeSubdomainId(nextDomainId, subdomainId);
    setSubdomainId(nextSub);
  }

  function handleSurpriseMe() {
    setErrorMsg(null);
    const surprise = buildSurpriseConfig(
      availableGeminiModels,
      availableOpenRouterModels
    );
    setDomainId(surprise.domainId);
    setSubdomainId(surprise.subdomainId);
    setTopic(surprise.topic);
    setMode(surprise.mode);
    setParticipantCount(surprise.participantCount);
    setDialogueTurns(surprise.dialogueTurns);
    setOrchestratorSelectionMode(surprise.orchestratorSelectionMode);
    if (surprise.orchestratorModel) {
      setOrchestratorModel(surprise.orchestratorModel);
    }
    setModelSelectionMode(surprise.modelSelectionMode);
    if (surprise.selectedModels.length > 0) {
      setSelectedModels(surprise.selectedModels);
    }
  }

  const refreshLiveModels = useCallback(
    async (
      accessToken?: string,
      overrideGemini?: string,
      overrideOpenRouter?: string
    ) => {
      setLoadingModels(true);
      try {
        let token = accessToken;
        if (!token) {
          const { data: sessionData } = await supabase.auth.getSession();
          token = sessionData.session?.access_token;
        }

        const headers: Record<string, string> = {
          "Content-Type": "application/json",
        };
        if (token) headers.Authorization = `Bearer ${token}`;

        const res = await fetch("/api/models", {
          method: "POST",
          headers,
          cache: "no-store",
          body: JSON.stringify({
            geminiKey: (overrideGemini ?? geminiKey).trim(),
            openrouterKey: (overrideOpenRouter ?? openrouterKey).trim(),
          }),
        });

        if (!res.ok) return;
        const data = await res.json();
        const gList: string[] = Array.isArray(data.geminiModels)
          ? data.geminiModels
          : [];
        const oList: string[] = Array.isArray(data.openrouterFreeModels)
          ? data.openrouterFreeModels
          : [];

        setAvailableGeminiModels(gList);
        setAvailableOpenRouterModels(oList);

        const orchOptions = [
          ...gList.map((m) => `google:${m}`),
          ...oList.map((m) => `openrouter:${m}`),
        ];
        if (orchOptions.length > 0) {
          setOrchestratorModel((prev) => prev || orchOptions[0]);
        }

        setSelectedModels((prev) => {
          const pool = oList.length > 0 ? oList : gList;
          if (pool.length === 0) return prev;
          return Array.from({ length: 5 }, (_, idx) =>
            prev[idx] && pool.includes(prev[idx])
              ? prev[idx]
              : pool[idx % pool.length]
          );
        });
      } finally {
        setLoadingModels(false);
      }
    },
    [supabase, geminiKey, openrouterKey]
  );

  const loadHistory = useCallback(async () => {
    const { data } = await supabase
      .from("debates")
      .select(
        "id, topic, domain_id, subdomain_id, orchestrator_model, mode, status, consensus_summary, created_at"
      )
      .order("created_at", { ascending: false })
      .limit(15);
    if (data) setHistory(data);
  }, [supabase]);

  const syncAccountData = useCallback(
    async (accessToken: string) => {
      loadHistory();
      try {
        const res = await fetch("/api/keys", {
          headers: { Authorization: `Bearer ${accessToken}` },
          cache: "no-store",
        });
        const rawText = await res.text();
        let keysJson: Record<string, unknown> = {};
        try {
          keysJson = rawText ? JSON.parse(rawText) : {};
        } catch {
          keysJson = {
            error: rawText || `R\u00e9ponse non-JSON (HTTP ${res.status})`,
          };
        }

        if (!res.ok) {
          setErrorMsg(
            `[GET /api/keys \u00b7 HTTP ${res.status}] ${
              typeof keysJson.error === "string"
                ? keysJson.error
                : "Erreur de synchronisation du profil."
            }`
          );
          await refreshLiveModels(accessToken);
          return;
        }

        const gKey =
          typeof keysJson.geminiKey === "string" ? keysJson.geminiKey : "";
        const oKey =
          typeof keysJson.openrouterKey === "string"
            ? keysJson.openrouterKey
            : "";
        setGeminiKey(gKey);
        setOpenrouterKey(oKey);
        localStorage.setItem("debat_gemini_key", gKey);
        localStorage.setItem("debat_openrouter_key", oKey);

        if (
          typeof keysJson.tokenBudget === "number" &&
          keysJson.tokenBudget > 0
        ) {
          setTokenBudget(keysJson.tokenBudget);
          localStorage.setItem("debat_token_budget", String(keysJson.tokenBudget));
        }
        if (typeof keysJson.tokensUsed === "number" && keysJson.tokensUsed >= 0) {
          setTokensUsed(keysJson.tokensUsed);
          localStorage.setItem("debat_tokens_used", String(keysJson.tokensUsed));
        }

        await refreshLiveModels(accessToken, gKey, oKey);
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : "Erreur r\u00e9seau";
        setErrorMsg(`[GET /api/keys] ${msg}`);
      }
    },
    [loadHistory, refreshLiveModels]
  );

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }
    setGeminiKey(localStorage.getItem("debat_gemini_key") || "");
    setOpenrouterKey(localStorage.getItem("debat_openrouter_key") || "");

    const savedBudget = Number(localStorage.getItem("debat_token_budget"));
    if (!Number.isNaN(savedBudget) && savedBudget > 0) {
      setTokenBudget(savedBudget);
    }
    const savedUsed = Number(localStorage.getItem("debat_tokens_used"));
    if (!Number.isNaN(savedUsed) && savedUsed >= 0) {
      setTokensUsed(savedUsed);
    }

    supabase.auth.getSession().then(({ data }) => {
      const session = data.session;
      setUser(session?.user ?? null);
      setLoadingAuth(false);
      if (session?.access_token) {
        syncAccountData(session.access_token);
      }
    });

    const { data: listener } = supabase.auth.onAuthStateChange(
      (_event, session) => {
        setUser(session?.user ?? null);
        setLoadingAuth(false);
        if (session?.access_token) {
          syncAccountData(session.access_token);
        }
      }
    );

    return () => {
      listener.subscription.unsubscribe();
    };
  }, [supabase, syncAccountData]);

  const addTokens = useCallback(
    async (n: number | undefined) => {
      if (!n || n <= 0) return;
      setTokensUsed((prev) => {
        const next = prev + n;
        localStorage.setItem("debat_tokens_used", String(next));
        supabase.auth.getSession().then(({ data }) => {
          const accessToken = data.session?.access_token;
          if (accessToken) {
            fetch("/api/keys", {
              method: "POST",
              headers: {
                "Content-Type": "application/json",
                Authorization: `Bearer ${accessToken}`,
              },
              body: JSON.stringify({ tokensUsed: next }),
            }).catch(() => {});
          }
        });
        return next;
      });
    },
    [supabase]
  );

  function handleLangChange(nextLang: UiLang) {
    setUiLang(nextLang);
    localStorage.setItem("debat_ui_lang", nextLang);
  }

  function updateParticipantModel(idx: number, modelId: string) {
    setSelectedModels((prev) => {
      const next = [...prev];
      next[idx] = modelId;
      return next;
    });
  }

  async function openSavedDebate(item: DebateRecord) {
    setErrorMsg(null);
    setEngineNotice(null);
    setProgressLabel(null);
    setDialogueEntries([]);
    setDialogueEvaluations([]);
    setParticipants([]);

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg(t.errSessionExpired);
      return;
    }

    try {
      const res = await fetch("/api/debate", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${accessToken}`,
        },
        body: JSON.stringify({
          step: "load",
          debateId: item.id,
          geminiKey: geminiKey.trim() || "placeholder",
          openrouterKey: openrouterKey.trim() || "placeholder",
        }),
      });
      const data = await res.json();
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur de chargement.");
        return;
      }

      const loadedDebate: DebateRecord = data.debate || item;
      const msgs: StoredMessage[] = data.messages || [];
      const evals: EvaluationResultItem[] = data.evaluations || [];
      const orchMsgs = msgs.filter((m) => m.speaker_role === "orchestrator");

      const partMsgs = msgs.filter((m) => m.speaker_role.startsWith("participant_"));
      const inferredDialogue =
        loadedDebate.mode === "dialogue" ||
        partMsgs.some((m) => m.round_number > 2) ||
        (partMsgs.length > 2 &&
          partMsgs.every(
            (m) =>
              m.speaker_role === "participant_1" ||
              m.speaker_role === "participant_2"
          ) &&
          !orchMsgs[1]);

      setMode(inferredDialogue ? "dialogue" : "debate");
      setActiveDebateId(loadedDebate.id);
      setTopic(loadedDebate.topic);
      const normDom = normalizeDomainId(loadedDebate.domain_id);
      setDomainId(normDom);
      setSubdomainId(normalizeSubdomainId(normDom, loadedDebate.subdomain_id));
      setFraming(orchMsgs[0]?.content ?? null);
      setFramingTokens(null);
      setSummary(loadedDebate.consensus_summary ?? null);
      setSummaryTokens(null);

      if (inferredDialogue) {
        setFollowUp(null);
        setFollowUpTokens(null);

        const restoredDialogue: DialogueEntry[] = partMsgs.map((m, idx) => {
          const pIdx = m.speaker_role === "participant_2" ? 1 : 0;
          const round = Math.max(
            1,
            Number(m.round_number) || Math.floor(idx / 2) + 1
          );
          return {
            id: m.id,
            round,
            participantIndex: pIdx,
            speaker: `IA ${pIdx + 1}`,
            modelUsed: m.model_used,
            text: m.content,
            tokensUsed: 0,
          };
        });
        setDialogueEntries(restoredDialogue);

        setDialogueEvaluations(
          evals.map((ev) => ({
            model: ev.participant_model,
            score: Number(ev.persuasion_score ?? ev.persuasionScore ?? 0),
            isWinner: Boolean(ev.is_winner ?? ev.isWinner),
            rationale: ev.judge_rationale ?? ev.judgeRationale ?? "",
          }))
        );

        const roundsCount = restoredDialogue.reduce(
          (maxR, e) => Math.max(maxR, e.round),
          2
        );
        setDialogueTurns(Math.min(5, Math.max(2, roundsCount)));
      } else {
        setFollowUp(orchMsgs[1]?.content ?? null);
        setFollowUpTokens(null);

        const map = new Map<number, ParticipantCard>();
        for (const m of partMsgs) {
          const num = parseInt(m.speaker_role.replace("participant_", ""), 10);
          const idx = Number.isNaN(num) ? 0 : num - 1;
          const matchedEval = evals.find(
            (e) => e.participant_model === m.model_used
          );
          const existing = map.get(idx) ?? {
            index: idx,
            label: `Participant ${String.fromCharCode(65 + idx)}`,
            modelUsed: m.model_used,
            turn1: null,
            turn1Tokens: null,
            turn2: null,
            turn2Tokens: null,
            persuasionScore: matchedEval
              ? Number(
                  matchedEval.persuasion_score ?? matchedEval.persuasionScore ?? 0
                )
              : null,
            isWinner: Boolean(matchedEval?.is_winner ?? matchedEval?.isWinner),
            judgeRationale:
              matchedEval?.judge_rationale ?? matchedEval?.judgeRationale ?? null,
            loading: false,
          };
          existing.modelUsed = m.model_used;
          if (m.round_number === 1) existing.turn1 = m.content;
          if (m.round_number === 2) existing.turn2 = m.content;
          map.set(idx, existing);
        }
        setParticipants(
          Array.from(map.values()).sort((a, b) => a.index - b.index)
        );
      }
    } catch {
      setErrorMsg("Erreur r\u00e9seau.");
    }
  }

  async function deleteDebate(debateId: string) {
    setErrorMsg(null);
    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg(t.errSessionExpired);
      return;
    }

    try {
      const res = await fetch("/api/debate", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${accessToken}`,
        },
        body: JSON.stringify({
          step: "delete",
          debateId,
          geminiKey: geminiKey.trim() || "placeholder",
          openrouterKey: openrouterKey.trim() || "placeholder",
        }),
      });
      const data = await res.json();
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur lors de la suppression.");
        return;
      }

      setHistory((prev) => prev.filter((d) => d.id !== debateId));
      if (activeDebateId === debateId) {
        setActiveDebateId(null);
        setFraming(null);
        setParticipants([]);
        setDialogueEntries([]);
        setDialogueEvaluations([]);
        setFollowUp(null);
        setSummary(null);
        setTopic("");
      }
    } catch {
      setErrorMsg("Erreur r\u00e9seau lors de la suppression.");
    }
  }

  async function signInWithGoogle() {
    setAuthMessage(null);
    const { error } = await supabase.auth.signInWithOAuth({
      provider: "google",
      options: { redirectTo: `${window.location.origin}/` },
    });
    if (error) setAuthMessage(error.message);
  }

  async function signInWithEmail(e: React.FormEvent) {
    e.preventDefault();
    setAuthMessage(null);
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) setAuthMessage(error.message);
  }

  async function signUpWithEmail() {
    setAuthMessage(null);
    const { error } = await supabase.auth.signUp({ email, password });
    setAuthMessage(error ? error.message : t.signupDoneMsg);
  }

  function openForgotPasswordForm() {
    setAuthMessage(null);
    setResetEmail(email.trim());
    setShowForgotPassword(true);
  }

  async function handleSendResetEmail(e: React.FormEvent) {
    e.preventDefault();
    setAuthMessage(null);

    const targetEmail = resetEmail.trim();
    if (!targetEmail) {
      setAuthMessage(t.resetEmailMissingMsg);
      return;
    }

    setSendingReset(true);
    try {
      const { error } = await supabase.auth.resetPasswordForEmail(targetEmail, {
        redirectTo: `${window.location.origin}/reinitialiser-mot-de-passe`,
      });
      if (error) {
        setAuthMessage(error.message);
      } else {
        setAuthMessage(t.resetEmailSentMsg);
      }
    } finally {
      setSendingReset(false);
    }
  }

  async function signOut() {
    await supabase.auth.signOut();
    setFraming(null);
    setParticipants([]);
    setDialogueEntries([]);
    setDialogueEvaluations([]);
    setFollowUp(null);
    setSummary(null);
    setActiveDebateId(null);
  }

  async function callStep(
    accessToken: string,
    step: string,
    extra: Record<string, unknown>
  ) {
    const res = await fetch("/api/debate", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${accessToken}`,
      },
      body: JSON.stringify({
        step,
        topic: topic.trim(),
        domainId,
        subdomainId,
        mode,
        geminiKey: geminiKey.trim(),
        openrouterKey: openrouterKey.trim(),
        participantCount: mode === "dialogue" ? 2 : participantCount,
        orchestratorSelectionMode,
        orchestratorModel,
        modelSelectionMode,
        selectedModels: selectedModels.slice(
          0,
          mode === "dialogue" ? 2 : participantCount
        ),
        orchestratorTimeoutMs,
        participantTimeoutMs,
        ...extra,
      }),
    });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.error || `Erreur \u00e0 l'\u00e9tape ${step}`);
    }
    if (data.notice) {
      setEngineNotice(data.notice);
    }
    if (typeof data.tokensUsed === "number") {
      addTokens(data.tokensUsed);
    }
    return data;
  }

  function applyEvaluationsToState(rawEvals: EvaluationResultItem[]) {
    if (!Array.isArray(rawEvals) || rawEvals.length === 0) return;

    setDialogueEvaluations(
      rawEvals.map((ev) => ({
        model: ev.participant_model,
        score: Number(ev.persuasionScore ?? ev.persuasion_score ?? 0),
        isWinner: Boolean(ev.isWinner ?? ev.is_winner),
        rationale: String(ev.judgeRationale ?? ev.judge_rationale ?? ""),
      }))
    );

    setParticipants((prev) =>
      prev.map((card, idx) => {
        const match =
          rawEvals.find(
            (ev) =>
              ev.participantIndex === card.index ||
              ev.participantIndex === idx
          ) ?? rawEvals.find((ev) => ev.participant_model === card.modelUsed);

        if (!match) return card;
        return {
          ...card,
          persuasionScore: Number(
            match.persuasionScore ?? match.persuasion_score ?? 0
          ),
          isWinner: Boolean(match.isWinner ?? match.is_winner),
          judgeRationale: String(
            match.judgeRationale ?? match.judge_rationale ?? ""
          ),
        };
      })
    );
  }

  async function startDebate(e: React.FormEvent) {
    e.preventDefault();
    setErrorMsg(null);
    setEngineNotice(null);
    setFraming(null);
    setFramingTokens(null);
    setFollowUp(null);
    setFollowUpTokens(null);
    setSummary(null);
    setSummaryTokens(null);
    setDialogueEntries([]);
    setDialogueEvaluations([]);
    setParticipants([]);
    setActiveDebateId(null);

    if (!topic.trim()) {
      setErrorMsg(t.errMissingTopic);
      return;
    }

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg(t.errSessionExpired);
      return;
    }

    setRunning(true);
    try {
      setProgressLabel("1 \u2014 Cadrage...");
      const { debateId } = await callStep(accessToken, "create", {});
      setActiveDebateId(debateId);

      const framingRes = await callStep(accessToken, "framing", { debateId });
      const framingText: string = framingRes.framing;
      setFraming(framingText);
      setFramingTokens(framingRes.tokensUsed ?? null);
      loadHistory();

      if (mode === "dialogue") {
        const collected: DialogueEntry[] = [];
        for (let round = 1; round <= dialogueTurns; round++) {
          for (let pIdx = 0; pIdx < 2; pIdx++) {
            const speakerName = `IA ${pIdx + 1}`;
            setProgressLabel(t.dialogueTurnLabel(round, speakerName));
            const replyRes = await callStep(accessToken, "dialogue_reply", {
              debateId,
              payload: {
                participantIndex: pIdx,
                roundNumber: round,
                framing: framingText,
                transcript: collected.map((c) => ({
                  speaker: `${c.speaker} (${c.modelUsed})`,
                  text: c.text,
                })),
              },
            });
            const entry: DialogueEntry = {
              id: `${round}-${pIdx}`,
              round,
              participantIndex: pIdx,
              speaker: replyRes.label || speakerName,
              modelUsed: replyRes.modelUsed,
              text: replyRes.text,
              tokensUsed: replyRes.tokensUsed ?? 0,
            };
            collected.push(entry);
            setDialogueEntries([...collected]);
          }
        }

        const contributions = [0, 1].map((pIdx) => {
          const pEntries = collected.filter((c) => c.participantIndex === pIdx);
          return {
            participantIndex: pIdx,
            label: `IA ${pIdx + 1}`,
            model: pEntries[0]?.modelUsed || "openrouter/free",
            argumentsText: pEntries.map((e) => e.text).join("\n"),
          };
        });

        setProgressLabel("Synth\u00e8se & notation...");
        const sumRes = await callStep(accessToken, "summary", {
          debateId,
          payload: {
            framing: framingText,
            dialogueEntries: collected.map((c) => ({
              speaker: `${c.speaker} (${c.modelUsed})`,
              text: c.text,
            })),
            contributions,
          },
        });
        setSummary(sumRes.summary);
        setSummaryTokens(sumRes.tokensUsed ?? null);
        applyEvaluationsToState(sumRes.evaluations ?? []);
      } else {
        const initialCards: ParticipantCard[] = Array.from(
          { length: participantCount },
          (_, idx) => ({
            index: idx,
            label: `Participant ${String.fromCharCode(65 + idx)}`,
            modelUsed:
              modelSelectionMode === "manual"
                ? selectedModels[idx] || "auto..."
                : "auto...",
            turn1: null,
            turn1Tokens: null,
            turn2: null,
            turn2Tokens: null,
            persuasionScore: null,
            isWinner: false,
            judgeRationale: null,
            loading: true,
          })
        );
        setParticipants(initialCards);

        setProgressLabel(t.turn1Label);
        const turn1Results = await Promise.all(
          initialCards.map(async (card) => {
            const res = await callStep(accessToken, "participant_turn1", {
              debateId,
              payload: { participantIndex: card.index, framing: framingText },
            });
            setParticipants((prev) =>
              prev.map((c) =>
                c.index === card.index
                  ? {
                      ...c,
                      label: res.label,
                      modelUsed: res.modelUsed,
                      turn1: res.text,
                      turn1Tokens: res.tokensUsed ?? null,
                      loading: false,
                    }
                  : c
              )
            );
            return {
              index: card.index,
              label: res.label,
              modelUsed: res.modelUsed as string,
              text: res.text as string,
            };
          })
        );

        let lastFollowUp: string | null = null;
        let lastTurn2: Array<{
          index: number;
          label: string;
          modelUsed: string;
          text: string;
        }> = [];

        if (challengeCount >= 1) {
          setProgressLabel(t.followUpTitle);
          const followRes = await callStep(accessToken, "followup", {
            debateId,
            payload: { framing: framingText, replies1: turn1Results },
          });
          lastFollowUp = followRes.followUp;
          setFollowUp(lastFollowUp);
          setFollowUpTokens(followRes.tokensUsed ?? null);

          setProgressLabel(t.turn2Label);
          setParticipants((prev) => prev.map((c) => ({ ...c, loading: true })));

          lastTurn2 = await Promise.all(
            turn1Results.map(async (r1) => {
              const res = await callStep(accessToken, "participant_turn2", {
                debateId,
                payload: {
                  participantIndex: r1.index,
                  framing: framingText,
                  reply1Text: r1.text,
                  followUp: lastFollowUp,
                },
              });
              setParticipants((prev) =>
                prev.map((c) =>
                  c.index === r1.index
                    ? {
                        ...c,
                        modelUsed: res.modelUsed,
                        turn2: res.text,
                        turn2Tokens: res.tokensUsed ?? null,
                        loading: false,
                      }
                    : c
                )
              );
              return {
                index: r1.index,
                label: r1.label,
                modelUsed: (res.modelUsed as string) || r1.modelUsed,
                text: res.text as string,
              };
            })
          );
        }

        const contributions = turn1Results.map((r1) => {
          const r2 = lastTurn2.find((t2) => t2.index === r1.index);
          const combinedText = [
            `Tour 1 : ${r1.text}`,
            r2 ? `Tour 2 : ${r2.text}` : "",
          ]
            .filter(Boolean)
            .join("\n");
          return {
            participantIndex: r1.index,
            label: r1.label,
            model: r2?.modelUsed || r1.modelUsed,
            argumentsText: combinedText,
          };
        });

        setProgressLabel(`${t.summaryTitle} & notation...`);
        const sumRes = await callStep(accessToken, "summary", {
          debateId,
          payload: {
            framing: framingText,
            replies1: turn1Results,
            followUp: lastFollowUp,
            replies2: lastTurn2,
            contributions,
          },
        });
        setSummary(sumRes.summary);
        setSummaryTokens(sumRes.tokensUsed ?? null);
        applyEvaluationsToState(sumRes.evaluations ?? []);
      }

      setProgressLabel(null);
      loadHistory();
    } catch (err: unknown) {
      setParticipants((prev) => prev.map((c) => ({ ...c, loading: false })));
      const msg =
        err instanceof Error ? err.message : "Erreur pendant l'orchestration.";
      if (msg.includes("cl\u00e9s Gemini et OpenRouter")) {
        setErrorMsg(t.errMissingKeys);
      } else {
        setErrorMsg(msg);
      }
    } finally {
      setRunning(false);
    }
  }

  const tokensRemaining = Math.max(0, tokenBudget - tokensUsed);
  const manualModelOptions = Array.from(
    new Set([
      ...availableOpenRouterModels,
      ...availableGeminiModels.map((m) => `google/${m}`),
    ])
  );
  const orchestratorOptions = Array.from(
    new Set([
      ...availableGeminiModels.map((m) => `google:${m}`),
      ...availableOpenRouterModels.map((m) => `openrouter:${m}`),
    ])
  );

  const langSwitcher = (
    <div className="flex items-center gap-2">
      <label htmlFor="uiLangSelect" className="text-xs text-slate-400">
        {t.uiLangLabel}
      </label>
      <select
        id="uiLangSelect"
        value={uiLang}
        onChange={(e) => handleLangChange(e.target.value as UiLang)}
        className="rounded-lg bg-slate-900/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
      >
        <option value="fr">Fran\u00e7ais</option>
        <option value="en">English</option>
        <option value="de">Deutsch</option>
        <option value="es">Espa\u00f1ol</option>
      </select>
    </div>
  );

  if (loadingAuth) {
    return (
      <main className="relative min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <ArenaBackdrop />
        <p className="relative z-10 text-slate-400">...</p>
      </main>
    );
  }

  if (!user) {
    return (
      <main className="relative min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <ArenaBackdrop />
        <div className="relative z-10 w-full max-w-md rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-6 space-y-6">
          <div className="flex items-start justify-between gap-2">
            <div>
              <h1 className="text-2xl font-semibold">AI Arena</h1>
              <p className="text-sm text-slate-400 mt-1">{t.loginSubtitle}</p>
            </div>
            {langSwitcher}
          </div>

          <button
            onClick={signInWithGoogle}
            className="w-full rounded-lg bg-white text-slate-950 font-medium py-2.5 px-4 hover:bg-slate-200 transition cursor-pointer"
          >
            {t.googleBtn}
          </button>

          <div className="border-t border-slate-800 pt-4">
            {!showForgotPassword ? (
              <>
                <p className="text-xs text-slate-400 mb-3">{t.emailSectionTitle}</p>
                <form onSubmit={signInWithEmail} className="space-y-3">
                  <input
                    type="email"
                    required
                    placeholder={t.emailPlaceholder}
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
                  />
                  <input
                    type="password"
                    required
                    placeholder={t.passwordPlaceholder}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
                  />
                  <div className="flex justify-end">
                    <button
                      type="button"
                      onClick={openForgotPasswordForm}
                      className="text-xs text-indigo-400 hover:text-indigo-300 underline cursor-pointer"
                    >
                      {t.forgotPasswordBtn}
                    </button>
                  </div>
                  <div className="flex gap-2">
                    <button
                      type="submit"
                      className="flex-1 rounded-lg bg-indigo-600 hover:bg-indigo-500 py-2 text-sm font-medium cursor-pointer"
                    >
                      {t.loginBtn}
                    </button>
                    <button
                      type="button"
                      onClick={signUpWithEmail}
                      className="flex-1 rounded-lg bg-slate-800 hover:bg-slate-700 py-2 text-sm font-medium cursor-pointer"
                    >
                      {t.signupBtn}
                    </button>
                  </div>
                </form>
              </>
            ) : (
              <form onSubmit={handleSendResetEmail} className="space-y-3">
                <div>
                  <h2 className="text-sm font-semibold text-slate-100">
                    {t.resetEmailTitle}
                  </h2>
                  <p className="text-xs text-slate-400 mt-1">
                    {t.resetEmailSubtitle}
                  </p>
                </div>
                <input
                  type="email"
                  required
                  placeholder={t.emailPlaceholder}
                  value={resetEmail}
                  onChange={(e) => setResetEmail(e.target.value)}
                  className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
                />
                <div className="flex gap-2">
                  <button
                    type="submit"
                    disabled={sendingReset}
                    className="flex-1 rounded-lg bg-indigo-600 hover:bg-indigo-500 disabled:opacity-50 py-2 text-sm font-medium cursor-pointer"
                  >
                    {t.sendResetEmailBtn}
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setShowForgotPassword(false);
                      setAuthMessage(null);
                    }}
                    className="rounded-lg bg-slate-800 hover:bg-slate-700 px-3 py-2 text-xs font-medium cursor-pointer"
                  >
                    {t.cancelResetBtn}
                  </button>
                </div>
              </form>
            )}
          </div>

          {authMessage && (
            <p className="text-xs text-amber-300 bg-amber-950/40 border border-amber-800/50 rounded-lg p-3">
              {authMessage}
            </p>
          )}
        </div>
      </main>
    );
  }

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-6xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">AI Arena</h1>
            <p className="text-sm text-slate-400">
              {t.connectedAs} {user.email}
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-3">
            <div className="rounded-lg border border-slate-800 bg-slate-900/90 backdrop-blur-sm px-3 py-1.5 text-xs text-slate-300">
              {t.tokensRemainingLabel}:{" "}
              <strong className="text-emerald-400">
                {tokensRemaining.toLocaleString()}
              </strong>{" "}
              <span className="text-slate-500">
                ({tokensUsed.toLocaleString()} {t.tokensUsedLabel.toLowerCase()})
              </span>
            </div>
            {langSwitcher}
            <Link
              className="rounded-lg border border-amber-600/60 bg-amber-950/50 px-3.5 py-1.5 text-sm text-amber-300 hover:bg-amber-900/60 transition"
              href="/hall-of-fame"
            >
              Hall of Fame
            </Link>
            <Link
              className="rounded-lg border border-slate-700 bg-slate-900/90 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-800 transition"
              href="/documentation"
            >
              {t.docLink}
            </Link>
            <Link
              className="rounded-lg border border-indigo-700/60 bg-indigo-950/60 px-3.5 py-1.5 text-sm text-indigo-300 hover:bg-indigo-900/60 transition"
              href="/profil"
            >
              {t.profileLink}
            </Link>
            <button
              onClick={signOut}
              className="rounded-lg border border-slate-700 bg-slate-900/90 px-3.5 py-1.5 text-sm text-slate-300 hover:bg-slate-800 cursor-pointer"
            >
              {t.logout}
            </button>
          </div>
        </header>

        <section className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          <div className="space-y-6">
            <div className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3">
              <h2 className="font-medium text-base">{t.historyTitle}</h2>
              {history.length === 0 ? (
                <p className="text-xs text-slate-400">{t.noHistory}</p>
              ) : (
                <ul className="space-y-2">
                  {history.map((item) => {
                    const isSelected = activeDebateId === item.id;
                    const domLabel = item.domain_id
                      ? getDomainLabel(item.domain_id)
                      : null;
                    const subLabel = item.subdomain_id
                      ? getSubdomainLabel(item.domain_id, item.subdomain_id)
                      : null;
                    return (
                      <li
                        key={item.id}
                        className={`flex items-start justify-between gap-2 rounded-lg border p-3 text-xs transition ${
                          isSelected
                            ? "bg-indigo-950/50 border-indigo-600/70"
                            : "bg-slate-950/90 border-slate-800 hover:border-slate-700 hover:bg-slate-900/80"
                        }`}
                      >
                        <button
                          type="button"
                          onClick={() => openSavedDebate(item)}
                          className="flex-1 text-left space-y-1 cursor-pointer"
                        >
                          <p className="font-medium text-slate-200 line-clamp-2">
                            {item.topic}
                          </p>
                          {(domLabel || subLabel) && (
                            <p className="text-[11px] text-indigo-300/90">
                              {domLabel}
                              {subLabel ? ` \u00b7 ${subLabel}` : ""}
                            </p>
                          )}
                          <p className="text-slate-400">
                            {item.mode === "dialogue" ? t.modeDialogue : t.modeDebate} \u00b7{" "}
                            {t.statusLabel} : {item.status} \u00b7 {t.clickToLoad}
                          </p>
                        </button>
                        <button
                          type="button"
                          onClick={() => deleteDebate(item.id)}
                          disabled={running}
                          title={t.deleteDebateTitle}
                          aria-label={t.deleteDebateTitle}
                          className="shrink-0 rounded px-2 py-1 text-slate-400 hover:text-rose-400 hover:bg-rose-950/40 disabled:opacity-40 transition cursor-pointer"
                        >
                          \u2715
                        </button>
                      </li>
                    );
                  })}
                </ul>
              )}
            </div>
          </div>

          <div className="lg:col-span-2 space-y-6">
            <form
              onSubmit={startDebate}
              className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4"
            >
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h2 className="font-medium text-base">{t.newTopicTitle}</h2>
                <div className="flex flex-wrap items-center gap-2">
                  <button
                    type="button"
                    onClick={handleSurpriseMe}
                    disabled={running}
                    className="rounded-lg border border-amber-500/60 bg-amber-500/15 hover:bg-amber-500/25 text-amber-200 px-3 py-1 text-xs font-medium disabled:opacity-50 transition cursor-pointer"
                  >
                    Surprends-moi
                  </button>
                  <label htmlFor="modeSelect" className="text-xs text-slate-400">
                    {t.modeLabel}
                  </label>
                  <select
                    id="modeSelect"
                    value={mode}
                    onChange={(e) => setMode(e.target.value as "debate" | "dialogue")}
                    disabled={running}
                    className="rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-1 text-xs text-slate-100"
                  >
                    <option value="debate">{t.modeDebate}</option>
                    <option value="dialogue">{t.modeDialogue}</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label
                    htmlFor="domainSelect"
                    className="block text-xs text-slate-400 mb-1"
                  >
                    Domaine
                  </label>
                  <select
                    id="domainSelect"
                    value={domainId}
                    onChange={(e) => handleDomainChange(e.target.value)}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
                  >
                    {KNOWLEDGE_TAXONOMY.map((d) => (
                      <option key={d.id} value={d.id}>
                        {d.label}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label
                    htmlFor="subdomainSelect"
                    className="block text-xs text-slate-400 mb-1"
                  >
                    Sous-domaine
                  </label>
                  <select
                    id="subdomainSelect"
                    value={subdomainId}
                    onChange={(e) => setSubdomainId(e.target.value)}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
                  >
                    {currentDomainDef.subdomains.map((sub) => (
                      <option key={sub.id} value={sub.id}>
                        {sub.label}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <textarea
                rows={3}
                value={topic}
                onChange={(e) => setTopic(e.target.value)}
                placeholder={t.topicPlaceholder}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-800 p-3 text-sm"
              />

              {mode === "debate" ? (
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  <div>
                    <label
                      htmlFor="participantCount"
                      className="block text-xs text-slate-400 mb-1"
                    >
                      {t.participantsLabel}
                    </label>
                    <select
                      id="participantCount"
                      value={participantCount}
                      onChange={(e) => setParticipantCount(Number(e.target.value))}
                      disabled={running}
                      className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
                    >
                      {[2, 3, 4, 5].map((n) => (
                        <option key={n} value={n}>
                          {t.participantsOption(n)}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div>
                    <label
                      htmlFor="challengeCount"
                      className="block text-xs text-slate-400 mb-1"
                    >
                      {t.challengesLabel}
                    </label>
                    <select
                      id="challengeCount"
                      value={challengeCount}
                      onChange={(e) => setChallengeCount(Number(e.target.value))}
                      disabled={running}
                      className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
                    >
                      {[0, 1, 2].map((n) => (
                        <option key={n} value={n}>
                          {t.challengesOption(n)}
                        </option>
                      ))}
                    </select>
                  </div>
                </div>
              ) : (
                <div>
                  <label
                    htmlFor="dialogueTurns"
                    className="block text-xs text-slate-400 mb-1"
                  >
                    {t.dialogueTurnsLabel}
                  </label>
                  <select
                    id="dialogueTurns"
                    value={dialogueTurns}
                    onChange={(e) => setDialogueTurns(Number(e.target.value))}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
                  >
                    {[2, 3, 4, 5].map((n) => (
                      <option key={n} value={n}>
                        {t.dialogueTurnsOption(n)}
                      </option>
                    ))}
                  </select>
                </div>
              )}

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 pt-1">
                <div>
                  <label
                    htmlFor="orchTimeout"
                    className="block text-xs text-slate-400 mb-1"
                  >
                    {t.orchestratorTimeoutLabel}
                  </label>
                  <select
                    id="orchTimeout"
                    value={orchestratorTimeoutMs}
                    onChange={(e) => setOrchestratorTimeoutMs(Number(e.target.value))}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-2.5 py-1.5 text-xs text-slate-100"
                  >
                    <option value={15000}>15s</option>
                    <option value={25000}>25s</option>
                    <option value={45000}>45s</option>
                    <option value={60000}>60s</option>
                  </select>
                </div>

                <div>
                  <label
                    htmlFor="partTimeout"
                    className="block text-xs text-slate-400 mb-1"
                  >
                    {t.participantTimeoutLabel}
                  </label>
                  <select
                    id="partTimeout"
                    value={participantTimeoutMs}
                    onChange={(e) => setParticipantTimeoutMs(Number(e.target.value))}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-2.5 py-1.5 text-xs text-slate-100"
                  >
                    <option value={15000}>15s</option>
                    <option value={25000}>25s</option>
                    <option value={45000}>45s</option>
                    <option value={60000}>60s</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 border-t border-slate-800/80 pt-3">
                <div>
                  <label
                    htmlFor="orchModeSelect"
                    className="block text-xs text-slate-400 mb-1"
                  >
                    Orchestrateur
                  </label>
                  <select
                    id="orchModeSelect"
                    value={orchestratorSelectionMode}
                    onChange={(e) =>
                      setOrchestratorSelectionMode(
                        e.target.value as "auto" | "manual"
                      )
                    }
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-xs text-slate-100"
                  >
                    <option value="auto">Automatique (dynamique)</option>
                    <option value="manual">Choix manuel du LLM orchestrateur</option>
                  </select>
                </div>

                {orchestratorSelectionMode === "manual" && (
                  <div>
                    <label
                      htmlFor="orchModelSelect"
                      className="block text-xs text-slate-400 mb-1"
                    >
                      Mod\u00e8le orchestrateur
                    </label>
                    <select
                      id="orchModelSelect"
                      value={orchestratorModel}
                      onChange={(e) => setOrchestratorModel(e.target.value)}
                      disabled={running || orchestratorOptions.length === 0}
                      className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-xs text-slate-100"
                    >
                      {orchestratorOptions.map((m) => (
                        <option key={m} value={m}>
                          {m}
                        </option>
                      ))}
                    </select>
                  </div>
                )}
              </div>

              <div className="space-y-2.5 border-t border-slate-800/80 pt-3">
                <div className="flex items-center justify-between gap-2">
                  <label htmlFor="modelMode" className="block text-xs text-slate-400">
                    {t.modelModeLabel}
                  </label>
                  <button
                    type="button"
                    disabled={running || loadingModels}
                    onClick={() => refreshLiveModels()}
                    className="text-[11px] text-indigo-400 hover:text-indigo-300 underline disabled:opacity-50 cursor-pointer"
                  >
                    {loadingModels ? "Actualisation..." : "Actualiser mod\u00e8les"}
                  </button>
                </div>
                <select
                  id="modelMode"
                  value={modelSelectionMode}
                  onChange={(e) =>
                    setModelSelectionMode(e.target.value as "auto" | "manual")
                  }
                  disabled={running}
                  className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-xs text-slate-100"
                >
                  <option value="auto">{t.modelModeAuto}</option>
                  <option value="manual">{t.modelModeManual}</option>
                </select>

                {modelSelectionMode === "manual" && (
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5 pt-1">
                    {Array.from(
                      { length: mode === "dialogue" ? 2 : participantCount },
                      (_, idx) => {
                        const label = `LLM #${idx + 1}`;
                        const currentVal =
                          selectedModels[idx] || manualModelOptions[idx] || "";
                        return (
                          <div key={idx}>
                            <label className="block text-[11px] text-slate-400 mb-1">
                              {t.participantModelLabel(label)}
                            </label>
                            <select
                              value={currentVal}
                              onChange={(e) =>
                                updateParticipantModel(idx, e.target.value)
                              }
                              disabled={running || manualModelOptions.length === 0}
                              className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-2.5 py-1.5 text-xs text-slate-100"
                            >
                              {manualModelOptions.map((m) => (
                                <option key={m} value={m}>
                                  {m}
                                </option>
                              ))}
                            </select>
                          </div>
                        );
                      }
                    )}
                  </div>
                )}
              </div>

              <div className="flex items-center justify-between gap-4">
                <button
                  type="submit"
                  disabled={running}
                  className="rounded-lg bg-indigo-600 hover:bg-indigo-500 disabled:opacity-50 px-5 py-2.5 text-sm font-medium cursor-pointer"
                >
                  {running ? t.runningBtn : t.launchBtn}
                </button>
                {progressLabel && (
                  <span className="text-xs text-indigo-300">{progressLabel}</span>
                )}
              </div>

              {engineNotice && (
                <div className="rounded-xl border border-amber-700/60 bg-amber-950/30 p-3.5 text-xs text-amber-200 space-y-1">
                  <p className="font-semibold text-amber-300">
                    Notification moteur / quota
                  </p>
                  <p>{engineNotice}</p>
                </div>
              )}

              {errorMsg && (
                <p className="text-sm text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
                  {errorMsg}
                </p>
              )}
            </form>

            {framing && (
              <div className="rounded-xl border border-indigo-900/60 bg-slate-900/90 backdrop-blur-sm p-5 space-y-2">
                <div className="flex items-center justify-between gap-2">
                  <h3 className="text-xs uppercase tracking-wider text-indigo-400 font-semibold">
                    {t.framingTitle}
                  </h3>
                  {framingTokens !== null && (
                    <span className="text-[11px] text-slate-400">
                      {t.tokensCallBadge(framingTokens)}
                    </span>
                  )}
                </div>
                <p className="text-sm whitespace-pre-line">{framing}</p>
              </div>
            )}

            {dialogueEntries.length > 0 && (
              <div className="space-y-3">
                {dialogueEntries.map((entry) => (
                  <div
                    key={entry.id}
                    className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-4 space-y-1.5"
                  >
                    <div className="flex items-center justify-between gap-2 text-xs">
                      <span className="font-semibold text-emerald-400 break-all">
                        {t.dialogueTurnLabel(entry.round, entry.modelUsed)}
                      </span>
                      {entry.tokensUsed > 0 && (
                        <span className="text-[11px] text-slate-400 shrink-0">
                          {t.tokensCallBadge(entry.tokensUsed)}
                        </span>
                      )}
                    </div>
                    <p className="text-sm whitespace-pre-line">{entry.text}</p>
                  </div>
                ))}
              </div>
            )}

            {dialogueEvaluations.length > 0 && (
              <div className="rounded-xl border border-amber-800/50 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3">
                <h3 className="text-xs uppercase tracking-wider text-amber-300 font-semibold">
                  \u00c9valuation de force de persuasion (Duel)
                </h3>
                <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                  {dialogueEvaluations.map((ev, i) => (
                    <div
                      key={`${ev.model}-${i}`}
                      className="rounded-lg border border-slate-800 bg-slate-950/90 p-3 space-y-1 text-xs"
                    >
                      <div className="flex items-center justify-between gap-2">
                        <span className="font-mono text-emerald-300 break-all">
                          {ev.model}
                        </span>
                        <span className="font-semibold text-amber-300 shrink-0">
                          {ev.score.toFixed(1)} / 100
                        </span>
                      </div>
                      {ev.isWinner && (
                        <p className="text-[11px] text-amber-300 font-medium">
                          Meilleure force de persuasion
                        </p>
                      )}
                      {ev.rationale && (
                        <p className="text-slate-300">{ev.rationale}</p>
                      )}
                    </div>
                  ))}
                </div>
              </div>
            )}

            {participants.length > 0 && (
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {participants.map((card) => {
                  const llmTitle =
                    card.modelUsed &&
                    card.modelUsed !== "auto..." &&
                    card.modelUsed !== "en attente..."
                      ? card.modelUsed
                      : modelSelectionMode === "manual"
                        ? selectedModels[card.index] || `LLM #${card.index + 1}`
                        : `LLM #${card.index + 1}`;

                  return (
                    <div
                      key={card.index}
                      className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3"
                    >
                      <div className="flex items-center justify-between gap-2 border-b border-slate-800 pb-2">
                        <h3 className="text-xs font-semibold text-emerald-400 break-all">
                          {llmTitle}
                        </h3>
                        <span className="text-[11px] text-slate-400 shrink-0">
                          {card.loading ? t.thinkingLabel : "OK"}
                        </span>
                      </div>

                      {card.turn1 ? (
                        <div className="space-y-1">
                          <div className="flex items-center justify-between text-[11px] uppercase tracking-wider text-slate-400">
                            <span>{t.turn1Label}</span>
                            {card.turn1Tokens !== null && (
                              <span className="normal-case">
                                {t.tokensCallBadge(card.turn1Tokens)}
                              </span>
                            )}
                          </div>
                          <p className="text-sm whitespace-pre-line">{card.turn1}</p>
                        </div>
                      ) : (
                        <p className="text-xs text-slate-500 italic">{t.waitingTurn1}</p>
                      )}

                      {card.turn2 && (
                        <div className="border-t border-slate-800 pt-2.5 space-y-1">
                          <div className="flex items-center justify-between text-[11px] uppercase tracking-wider text-amber-300/90">
                            <span>{t.turn2Label}</span>
                            {card.turn2Tokens !== null && (
                              <span className="normal-case">
                                {t.tokensCallBadge(card.turn2Tokens)}
                              </span>
                            )}
                          </div>
                          <p className="text-sm whitespace-pre-line">{card.turn2}</p>
                        </div>
                      )}

                      {card.persuasionScore !== null && (
                        <div className="border-t border-slate-800 pt-2.5 space-y-1 text-xs">
                          <div className="flex items-center justify-between">
                            <span className="text-amber-300 font-semibold">
                              Force de persuasion : {card.persuasionScore.toFixed(1)} / 100
                            </span>
                            {card.isWinner && (
                              <span className="rounded bg-amber-500/20 border border-amber-500/50 px-1.5 py-0.5 text-[10px] text-amber-300">
                                Vainqueur
                              </span>
                            )}
                          </div>
                          {card.judgeRationale && (
                            <p className="text-slate-300">{card.judgeRationale}</p>
                          )}
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            )}

            {followUp && (
              <div className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-2">
                <div className="flex items-center justify-between gap-2">
                  <h3 className="text-xs uppercase tracking-wider text-amber-300 font-semibold">
                    {t.followUpTitle}
                  </h3>
                  {followUpTokens !== null && (
                    <span className="text-[11px] text-slate-400">
                      {t.tokensCallBadge(followUpTokens)}
                    </span>
                  )}
                </div>
                <p className="text-sm whitespace-pre-line">{followUp}</p>
              </div>
            )}

            {summary && (
              <div className="rounded-xl border border-emerald-900/60 bg-slate-900/90 backdrop-blur-sm p-5 space-y-2">
                <div className="flex items-center justify-between gap-2">
                  <h3 className="text-xs uppercase tracking-wider text-emerald-400 font-semibold">
                    {t.summaryTitle}
                  </h3>
                  {summaryTokens !== null && (
                    <span className="text-[11px] text-slate-400">
                      {t.tokensCallBadge(summaryTokens)}
                    </span>
                  )}
                </div>
                <p className="text-sm whitespace-pre-line">{summary}</p>
              </div>
            )}
          </div>
        </section>
      </div>
    </main>
  );
}
'@

Write-Utf8NoBom "src\lib\taxonomy.ts" $taxonomyCode
Write-Utf8NoBom "src\app\api\evaluations\route.ts" $evaluationsRouteCode
Write-Utf8NoBom "src\app\api\debate\route.ts" $debateRouteCode
Write-Utf8NoBom "src\app\hall-of-fame\page.tsx" $hallOfFameCode
Write-Utf8NoBom "src\app\page.tsx" $homePageCode

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}