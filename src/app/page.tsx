"use client";

import { PageFooter } from "@/components/PageFooter";

import { FormattedLlmResponse } from "@/components/FormattedLlmResponse";
import { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import { computeArenaPoints } from "@/lib/scoring";
import {
  KNOWLEDGE_TAXONOMY,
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
  domain?: string | null;
  subdomain?: string | null;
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
  pointsEarned: number | null;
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
  pointsEarned?: number;
  is_winner?: boolean;
  isWinner?: boolean;
  judge_rationale?: string | null;
  judgeRationale?: string | null;
}

const SURPRISE_TOPICS_BY_LANG: Record<UiLang, string[]> = {
  fr: [
    "L'intelligence artificielle générale peut-elle posséder une conscience phénoménale ou seulement simuler ses comportements ?",
    "Faut-il instaurer une taxe sur l'énergie consommée par les grands centres de données d'IA ?",
    "La démocratie représentative est-elle mieux servie par le tirage au sort citoyen ou par l'élection classique ?",
    "Les mathématiques sont-elles découvertes dans une réalité objective ou inventées par l'esprit humain ?",
    "La préservation du patrimoine culturel doit-elle primer sur l'adaptation urbaine face au changement climatique ?",
  ],
  en: [
    "Can artificial general intelligence possess genuine phenomenal consciousness, or only simulate its behavioral markers?",
    "Should governments impose a dedicated energy levy on large-scale AI data centers?",
    "Is representative democracy better served by sortition (citizens' assemblies) or traditional elections?",
    "Are mathematical structures discovered in an objective realm or invented by human cognition?",
    "Should cultural heritage preservation take priority over urban adaptation to climate change?",
  ],
  de: [
    "Kann künstliche allgemeine Intelligenz echtes phänomenales Bewusstsein besitzen oder nur dessen Verhalten simulieren?",
    "Sollte eine gezielte Energieabgabe auf große KI-Rechenzentren erhoben werden?",
    "Dient die repräsentative Demokratie besser dem Losverfahren (Bürgerräten) oder klassischen Wahlen?",
    "Werden mathematische Strukturen in einer objektiven Realität entdeckt oder vom menschlichen Geist erfunden?",
    "Sollte der Schutz des kulturellen Erbes Vorrang vor der baulichen Anpassung an den Klimawandel haben?",
  ],
  es: [
    "¿Puede la inteligencia artificial general poseer conciencia fenoménica real o solo simular sus conductas?",
    "¿Debería aplicarse un gravamen energético específico a los grandes centros de datos de IA?",
    "¿La democracia representativa funciona mejor mediante sorteo ciudadano o mediante elecciones tradicionales?",
    "¿Las estructuras matemáticas se descubren en un plano objetivo o se inventan en la mente humana?",
    "¿Debe primar la preservación del patrimonio cultural sobre la adaptación urbana al cambio climático?",
  ],
};

const EXTRA_LABELS: Record<
  UiLang,
  {
    surpriseBtn: string;
    autoClassTitle: string;
    autoClassHint: string;
    taxonomyRefLabel: string;
    orchestratorLabel: string;
    orchModeAuto: string;
    orchModeManual: string;
    orchModelLabel: string;
    refreshModelsBtn: string;
    refreshingModelsBtn: string;
    engineNoticeTitle: string;
    persuasionTitle: string;
    bestPersuasion: string;
    persuasionScoreLabel: string;
    winnerBadge: string;
    classifyingProgress: string;
    framingProgress: string;
    scoringProgress: string;
  }
> = {
  fr: {
    surpriseBtn: "Surprends-moi !",
    autoClassTitle: "Classification automatique par l'orchestrateur :",
    autoClassHint: "Déterminée à partir de votre sujet au lancement",
    taxonomyRefLabel: "Référentiel",
    orchestratorLabel: "Orchestrateur",
    orchModeAuto: "Automatique (dynamique)",
    orchModeManual: "Choix manuel du LLM orchestrateur",
    orchModelLabel: "Modèle orchestrateur",
    refreshModelsBtn: "Actualiser modèles",
    refreshingModelsBtn: "Actualisation...",
    engineNoticeTitle: "Notification moteur / quota",
    persuasionTitle: "Évaluation de force de persuasion (Duel)",
    bestPersuasion: "Meilleure force de persuasion",
    persuasionScoreLabel: "Force de persuasion",
    winnerBadge: "Vainqueur",
    classifyingProgress: "Classification par l'orchestrateur...",
    framingProgress: "1 — Cadrage...",
    scoringProgress: "& notation...",
  },
  en: {
    surpriseBtn: "Surprise me!",
    autoClassTitle: "Automatic classification by the orchestrator:",
    autoClassHint: "Determined from your topic upon launch",
    taxonomyRefLabel: "Taxonomy",
    orchestratorLabel: "Orchestrator",
    orchModeAuto: "Automatic (dynamic)",
    orchModeManual: "Manual orchestrator LLM selection",
    orchModelLabel: "Orchestrator model",
    refreshModelsBtn: "Refresh models",
    refreshingModelsBtn: "Refreshing...",
    engineNoticeTitle: "Engine / quota notice",
    persuasionTitle: "Persuasion strength evaluation (Duel)",
    bestPersuasion: "Strongest persuasion",
    persuasionScoreLabel: "Persuasion score",
    winnerBadge: "Winner",
    classifyingProgress: "Classifying with orchestrator...",
    framingProgress: "1 — Framing...",
    scoringProgress: "& scoring...",
  },
  de: {
    surpriseBtn: "Überrasch mich!",
    autoClassTitle: "Automatische Klassifizierung durch den Orchestrator:",
    autoClassHint: "Wird beim Start aus Ihrem Thema bestimmt",
    taxonomyRefLabel: "Referenzrahmen",
    orchestratorLabel: "Orchestrator",
    orchModeAuto: "Automatisch (dynamisch)",
    orchModeManual: "Manuelle Auswahl des Orchestrator-LLM",
    orchModelLabel: "Orchestrator-Modell",
    refreshModelsBtn: "Modelle aktualisieren",
    refreshingModelsBtn: "Aktualisiere...",
    engineNoticeTitle: "Engine- / Kontingent-Hinweis",
    persuasionTitle: "Bewertung der Überzeugungskraft (Duell)",
    bestPersuasion: "Stärkste Überzeugungskraft",
    persuasionScoreLabel: "Überzeugungskraft",
    winnerBadge: "Sieger",
    classifyingProgress: "Klassifizierung durch Orchestrator...",
    framingProgress: "1 — Rahmung...",
    scoringProgress: "& Bewertung...",
  },
  es: {
    surpriseBtn: "¡Sorpréndeme!",
    autoClassTitle: "Clasificación automática por el orquestador:",
    autoClassHint: "Se determina a partir de tu tema al iniciar",
    taxonomyRefLabel: "Referencia",
    orchestratorLabel: "Orquestador",
    orchModeAuto: "Automático (dinámico)",
    orchModeManual: "Selección manual del LLM orquestador",
    orchModelLabel: "Modelo orquestador",
    refreshModelsBtn: "Actualizar modelos",
    refreshingModelsBtn: "Actualizando...",
    engineNoticeTitle: "Aviso de motor / cuota",
    persuasionTitle: "Evaluación de fuerza de persuasión (Duelo)",
    bestPersuasion: "Mayor fuerza de persuasión",
    persuasionScoreLabel: "Fuerza de persuasión",
    winnerBadge: "Ganador",
    classifyingProgress: "Clasificando con el orquestador...",
    framingProgress: "1 — Planteamiento...",
    scoringProgress: "& puntuación...",
  },
};

export default function HomePage() {
  const [supabase] = useState(() => createClient());

  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const t = UI_TEXT[uiLang];
  const lx = EXTRA_LABELS[uiLang];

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

  const [classifiedDomainId, setClassifiedDomainId] = useState<string | null>(null);
  const [classifiedSubdomainId, setClassifiedSubdomainId] = useState<string | null>(
    null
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

  function handleSurpriseMe() {
    setErrorMsg(null);
    const poolTopics = SURPRISE_TOPICS_BY_LANG[uiLang] || SURPRISE_TOPICS_BY_LANG.fr;
    const pickedTopic =
      poolTopics[Math.floor(Math.random() * poolTopics.length)] || poolTopics[0];
    const pickedMode: "debate" | "dialogue" =
      Math.random() < 0.45 ? "dialogue" : "debate";
    const pickedParticipants = 2 + Math.floor(Math.random() * 4);
    const pickedTurns = 2 + Math.floor(Math.random() * 3);

    setClassifiedDomainId(null);
    setClassifiedSubdomainId(null);
    setTopic(pickedTopic);
    setMode(pickedMode);
    setParticipantCount(pickedParticipants);
    setDialogueTurns(pickedTurns);
    setOrchestratorSelectionMode("auto");
    setModelSelectionMode("auto");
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
        const rawBody = await res.text();
      if (!rawBody || !rawBody.trim()) {
        setErrorMsg(`RÃ©ponse vide du serveur (HTTP ${res.status}) lors du chargement du dÃ©bat.`);
        return;
      }
      let data: Record<string, unknown>;
      try {
        data = JSON.parse(rawBody) as Record<string, unknown>;
      } catch {
        setErrorMsg(`RÃ©ponse JSON invalide (HTTP ${res.status}) : ${rawBody.slice(0, 180)}`);
        return;
      }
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
      .select("*")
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
            error: rawText || `Réponse non-JSON (HTTP ${res.status})`,
          };
        }

        if (!res.ok) {
          setErrorMsg(
            `[GET /api/keys · HTTP ${res.status}] ${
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
        const msg = err instanceof Error ? err.message : "Erreur réseau";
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
      interface LoadDebateResponse {
        error?: string;
        debate?: DebateRecord;
        messages?: StoredMessage[];
        evaluations?: EvaluationResultItem[];
      }

      const rawBody = await res.text();
      if (!rawBody || !rawBody.trim()) {
        setErrorMsg(`RÃ©ponse vide du serveur (HTTP ${res.status}) lors du chargement du dÃ©bat.`);
        return;
      }

      let data: LoadDebateResponse;
      try {
        data = JSON.parse(rawBody) as LoadDebateResponse;
      } catch {
        setErrorMsg(`RÃ©ponse JSON invalide (HTTP ${res.status}) : ${rawBody.slice(0, 180)}`);
        return;
      }

      if (!res.ok) {
        setErrorMsg(data.error || `Erreur de chargement (HTTP ${res.status}).`);
        return;
      }

      const loadedDebate: DebateRecord = data.debate ?? item;
      const msgs: StoredMessage[] = Array.isArray(data.messages) ? data.messages : [];
      const evals: EvaluationResultItem[] = Array.isArray(data.evaluations) ? data.evaluations : [];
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
      const normDom = normalizeDomainId(
        loadedDebate.domain_id || loadedDebate.domain
      );
      const normSub = normalizeSubdomainId(
        normDom,
        loadedDebate.subdomain_id || loadedDebate.subdomain
      );
      setClassifiedDomainId(normDom);
      setClassifiedSubdomainId(normSub);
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
            pointsEarned: matchedEval
              ? computeArenaPoints({
                  persuasionScore: Number(
                    matchedEval.persuasion_score ?? matchedEval.persuasionScore ?? 0
                  ),
                  isWinner: Boolean(matchedEval.is_winner ?? matchedEval.isWinner),
                  mode: "debate",
                }).pointsEarned
              : null,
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
    } catch (err: unknown) { const detail = err instanceof Error ? err.message : String(err ?? "Erreur inconnue"); setErrorMsg(`Erreur chargement dÃ©bat : ${detail}`); }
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
      const data = (await (async () => { const __raw = await res.text(); if (!__raw || !__raw.trim()) throw new Error("RÃ©ponse vide du serveur (HTTP " + res.status + ")"); try { return JSON.parse(__raw); } catch { throw new Error("RÃ©ponse JSON invalide (HTTP " + res.status + ") : " + __raw.slice(0, 180)); } })());
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur lors de la suppression.");
        return;
      }

      setHistory((prev) => prev.filter((d) => d.id !== debateId));
      if (activeDebateId === debateId) {
        setActiveDebateId(null);
        setClassifiedDomainId(null);
        setClassifiedSubdomainId(null);
        setFraming(null);
        setParticipants([]);
        setDialogueEntries([]);
        setDialogueEvaluations([]);
        setFollowUp(null);
        setSummary(null);
        setTopic("");
      }
    } catch (err: unknown) { const detail = err instanceof Error ? err.message : String(err ?? "Erreur inconnue"); setErrorMsg(`Erreur chargement dÃ©bat : ${detail}`); }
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
    setClassifiedDomainId(null);
    setClassifiedSubdomainId(null);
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
        domainId: classifiedDomainId,
        subdomainId: classifiedSubdomainId,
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
    const data = (await (async () => { const __raw = await res.text(); if (!__raw || !__raw.trim()) throw new Error("RÃ©ponse vide du serveur (HTTP " + res.status + ")"); try { return JSON.parse(__raw); } catch { throw new Error("RÃ©ponse JSON invalide (HTTP " + res.status + ") : " + __raw.slice(0, 180)); } })());
    if (!res.ok) {
      throw new Error(data.error || `Erreur à l'étape ${step}`);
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
          pointsEarned: typeof match.pointsEarned === "number" ? match.pointsEarned : computeArenaPoints({ persuasionScore: Number(match.persuasionScore ?? match.persuasion_score ?? 0), isWinner: Boolean(match.isWinner ?? match.is_winner), mode }).pointsEarned,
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
    setClassifiedDomainId(null);
    setClassifiedSubdomainId(null);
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
      setProgressLabel(lx.classifyingProgress);
      const classRes = await callStep(accessToken, "classify", {});
      const domId: string = classRes.domainId;
      const subId: string = classRes.subdomainId;
      setClassifiedDomainId(domId);
      setClassifiedSubdomainId(subId);

      setProgressLabel(lx.framingProgress);
      const { debateId } = await callStep(accessToken, "create", {
        domainId: domId,
        subdomainId: subId,
      });
      setActiveDebateId(debateId);

      const framingRes = await callStep(accessToken, "framing", {
        debateId,
        domainId: domId,
        subdomainId: subId,
      });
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
              domainId: domId,
              subdomainId: subId,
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

        setProgressLabel(`${t.summaryTitle} ${lx.scoringProgress}`);
        const sumRes = await callStep(accessToken, "summary", {
          debateId,
          domainId: domId,
          subdomainId: subId,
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
            pointsEarned: null,
            loading: true,
          })
        );
        setParticipants(initialCards);

        setProgressLabel(t.turn1Label);
        const turn1Results = await Promise.all(
          initialCards.map(async (card) => {
            const res = await callStep(accessToken, "participant_turn1", {
              debateId,
              domainId: domId,
              subdomainId: subId,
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
            domainId: domId,
            subdomainId: subId,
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
                domainId: domId,
                subdomainId: subId,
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

        setProgressLabel(`${t.summaryTitle} ${lx.scoringProgress}`);
        const sumRes = await callStep(accessToken, "summary", {
          debateId,
          domainId: domId,
          subdomainId: subId,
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
      if (msg.includes("clés Gemini et OpenRouter")) {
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
        <option value="fr">Français</option>
        <option value="en">English</option>
        <option value="es">Español</option>
      </select>
    </div>
  );

  if (loadingAuth) {
    return (
      <main className="relative min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <ArenaBackdrop />
        <p className="relative z-10 text-slate-400">...</p>
        <PageFooter pageKey="home" lang={uiLang} />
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
        <PageFooter pageKey="home" lang={uiLang} />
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
                    const rawDom = item.domain_id || item.domain;
                    const rawSub = item.subdomain_id || item.subdomain;
                    const domLabel = rawDom ? getDomainLabel(rawDom) : null;
                    const subLabel = rawDom
                      ? getSubdomainLabel(rawDom, rawSub)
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
                              {subLabel ? ` · ${subLabel}` : ""}
                            </p>
                          )}
                          <p className="text-slate-400">
                            {item.mode === "dialogue" ? t.modeDialogue : t.modeDebate} ·{" "}
                            {t.statusLabel} : {item.status} · {t.clickToLoad}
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
                          ✕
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
                    {lx.surpriseBtn}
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

              <textarea
                rows={3}
                value={topic}
                onChange={(e) => setTopic(e.target.value)}
                placeholder={t.topicPlaceholder}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-800 p-3 text-sm"
              />

              <div className="rounded-lg border border-slate-800/90 bg-slate-950/70 p-3 text-xs space-y-1.5">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <span className="text-slate-400">{lx.autoClassTitle}</span>
                  {classifiedDomainId && classifiedSubdomainId ? (
                    <span className="font-medium text-indigo-300">
                      {getDomainLabel(classifiedDomainId)} ·{" "}
                      {getSubdomainLabel(
                        classifiedDomainId,
                        classifiedSubdomainId
                      )}
                    </span>
                  ) : (
                    <span className="text-slate-500 italic">
                      {lx.autoClassHint}
                    </span>
                  )}
                </div>
                <p className="text-[11px] text-slate-500">
                  {lx.taxonomyRefLabel} ({KNOWLEDGE_TAXONOMY.length}) :{" "}
                  {KNOWLEDGE_TAXONOMY.map((d) => d.label).join(" · ")}
                </p>
              </div>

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
                    {lx.orchestratorLabel}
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
                    <option value="auto">{lx.orchModeAuto}</option>
                    <option value="manual">{lx.orchModeManual}</option>
                  </select>
                </div>

                {orchestratorSelectionMode === "manual" && (
                  <div>
                    <label
                      htmlFor="orchModelSelect"
                      className="block text-xs text-slate-400 mb-1"
                    >
                      {lx.orchModelLabel}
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
                    {loadingModels ? lx.refreshingModelsBtn : lx.refreshModelsBtn}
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
                    {lx.engineNoticeTitle}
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
                <FormattedLlmResponse content={framing} variant="framing" className="text-sm" />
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
                    <FormattedLlmResponse content={entry.text} variant="turn" className="text-sm" />
                  </div>
                ))}
              </div>
            )}

            {dialogueEvaluations.length > 0 && (
              <div className="rounded-xl border border-amber-800/50 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3">
                <h3 className="text-xs uppercase tracking-wider text-amber-300 font-semibold">
                  {lx.persuasionTitle}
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
                          {lx.bestPersuasion}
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
                          <FormattedLlmResponse content={card.turn1} variant="turn" className="text-sm" />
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
                          <FormattedLlmResponse content={card.turn2} variant="turn" className="text-sm" />
                        </div>
                      )}

                      {card.persuasionScore !== null && (
                        <div className="border-t border-slate-800 pt-2.5 space-y-1 text-xs">
                          <div className="flex items-center justify-between">
                            <span className="text-amber-300 font-semibold">
                              {lx.persuasionScoreLabel} : {card.persuasionScore.toFixed(1)} / 100
                            </span>
                            {card.isWinner && (
                              <span className="rounded bg-amber-500/20 border border-amber-500/50 px-1.5 py-0.5 text-[10px] text-amber-300">
                                {lx.winnerBadge}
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
                <FormattedLlmResponse content={followUp} variant="followup" className="text-sm" />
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
                <FormattedLlmResponse content={summary} variant="summary" className="text-sm" />
              </div>
            )}
          </div>
        </section>
      </div>
      <PageFooter pageKey="home" lang={uiLang} />
    </main>
  );
}

