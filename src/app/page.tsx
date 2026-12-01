"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import type { User } from "@supabase/supabase-js";

const FREE_MODELS = [
  "meta-llama/llama-3.3-70b-instruct:free",
  "qwen/qwen-2.5-72b-instruct:free",
  "mistralai/mistral-small-3.1-24b-instruct:free",
  "google/gemma-3-27b-it:free",
  "deepseek/deepseek-r1-0528:free",
  "openrouter/free",
];

interface DebateRecord {
  id: string;
  topic: string;
  status: string;
  consensus_summary: string | null;
  created_at: string;
}

interface ParticipantCard {
  index: number;
  label: string;
  modelUsed: string;
  turn1: string | null;
  turn2: string | null;
  loading: boolean;
}

interface StoredMessage {
  id: string;
  round_number: number;
  speaker_role: string;
  model_used: string;
  content: string;
}

export default function HomePage() {
  const supabase = createClient();

  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const t = UI_TEXT[uiLang];

  const [user, setUser] = useState<User | null>(null);
  const [loadingAuth, setLoadingAuth] = useState(true);

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [authMessage, setAuthMessage] = useState<string | null>(null);

  const [geminiKey, setGeminiKey] = useState("");
  const [openrouterKey, setOpenrouterKey] = useState("");

  const [participantCount, setParticipantCount] = useState<number>(3);
  const [modelSelectionMode, setModelSelectionMode] = useState<"auto" | "manual">("auto");
  const [selectedModels, setSelectedModels] = useState<string[]>([
    FREE_MODELS[0],
    FREE_MODELS[1],
    FREE_MODELS[2],
    FREE_MODELS[3],
    FREE_MODELS[4],
  ]);
  const [orchestratorTimeoutMs, setOrchestratorTimeoutMs] = useState<number>(25000);
  const [participantTimeoutMs, setParticipantTimeoutMs] = useState<number>(25000);

  const [topic, setTopic] = useState("");
  const [running, setRunning] = useState(false);
  const [progressLabel, setProgressLabel] = useState<string | null>(null);
  const [stepIndex, setStepIndex] = useState<number>(0);
  const [engineNotice, setEngineNotice] = useState<string | null>(null);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const [activeDebateId, setActiveDebateId] = useState<string | null>(null);
  const [framing, setFraming] = useState<string | null>(null);
  const [participants, setParticipants] = useState<ParticipantCard[]>([]);
  const [followUp, setFollowUp] = useState<string | null>(null);
  const [summary, setSummary] = useState<string | null>(null);

  const [history, setHistory] = useState<DebateRecord[]>([]);

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }
    setGeminiKey(localStorage.getItem("debat_gemini_key") || "");
    setOpenrouterKey(localStorage.getItem("debat_openrouter_key") || "");

    supabase.auth.getUser().then(({ data }) => {
      setUser(data.user ?? null);
      setLoadingAuth(false);
      if (data.user) loadHistory();
    });

    const { data: listener } = supabase.auth.onAuthStateChange((_event, session) => {
      setUser(session?.user ?? null);
      if (session?.user) loadHistory();
    });

    return () => {
      listener.subscription.unsubscribe();
    };
  }, []);

  function handleLangChange(nextLang: UiLang) {
    setUiLang(nextLang);
    localStorage.setItem("debat_ui_lang", nextLang);
  }

  function updateParticipantModel(idx: number, modelId: string) {
    setSelectedModels((prev) => prev.map((m, i) => (i === idx ? modelId : m)));
  }

  async function loadHistory() {
    const { data } = await supabase
      .from("debates")
      .select("id, topic, status, consensus_summary, created_at")
      .order("created_at", { ascending: false })
      .limit(15);
    if (data) setHistory(data);
  }

  async function openSavedDebate(item: DebateRecord) {
    setErrorMsg(null);
    setEngineNotice(null);
    setProgressLabel(null);
    setStepIndex(0);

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

      const msgs: StoredMessage[] = data.messages || [];
      const orchMsgs = msgs.filter((m) => m.speaker_role === "orchestrator");
      setActiveDebateId(item.id);
      setTopic(item.topic);
      setFraming(orchMsgs[0]?.content ?? null);
      setFollowUp(orchMsgs[1]?.content ?? null);
      setSummary(item.consensus_summary ?? null);

      const map = new Map<number, ParticipantCard>();
      for (const m of msgs) {
        if (m.speaker_role.startsWith("participant_")) {
          const num = parseInt(m.speaker_role.replace("participant_", ""), 10);
          const idx = Number.isNaN(num) ? 0 : num - 1;
          const existing = map.get(idx) ?? {
            index: idx,
            label: `Participant ${String.fromCharCode(65 + idx)}`,
            modelUsed: m.model_used,
            turn1: null,
            turn2: null,
            loading: false,
          };
          existing.modelUsed = m.model_used;
          if (m.round_number === 1) existing.turn1 = m.content;
          if (m.round_number === 2) existing.turn2 = m.content;
          map.set(idx, existing);
        }
      }
      setParticipants(Array.from(map.values()).sort((a, b) => a.index - b.index));
    } catch {
      setErrorMsg("Erreur réseau.");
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
        setFollowUp(null);
        setSummary(null);
        setTopic("");
      }
    } catch {
      setErrorMsg("Erreur réseau lors de la suppression.");
    }
  }

  function saveKeys() {
    localStorage.setItem("debat_gemini_key", geminiKey.trim());
    localStorage.setItem("debat_openrouter_key", openrouterKey.trim());
    setAuthMessage(t.keysSavedMsg);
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

  async function signOut() {
    await supabase.auth.signOut();
    setFraming(null);
    setParticipants([]);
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
        geminiKey: geminiKey.trim(),
        openrouterKey: openrouterKey.trim(),
        participantCount,
        modelSelectionMode,
        selectedModels: selectedModels.slice(0, participantCount),
        orchestratorTimeoutMs,
        participantTimeoutMs,
        ...extra,
      }),
    });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.error || `Erreur à l'étape ${step}`);
    }
    if (data.notice) {
      setEngineNotice(data.notice);
    }
    return data;
  }

  async function startDebate(e: React.FormEvent) {
    e.preventDefault();
    setErrorMsg(null);
    setEngineNotice(null);
    setFraming(null);
    setFollowUp(null);
    setSummary(null);
    setActiveDebateId(null);
    setStepIndex(0);

    if (!topic.trim()) {
      setErrorMsg(t.errMissingTopic);
      return;
    }
    if (!geminiKey.trim() || !openrouterKey.trim()) {
      setErrorMsg(t.errMissingKeys);
      return;
    }

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg(t.errSessionExpired);
      return;
    }

    const initialCards: ParticipantCard[] = Array.from(
      { length: participantCount },
      (_, idx) => ({
        index: idx,
        label: `Participant ${String.fromCharCode(65 + idx)}`,
        modelUsed:
          modelSelectionMode === "manual" ? selectedModels[idx] : "auto...",
        turn1: null,
        turn2: null,
        loading: true,
      })
    );
    setParticipants(initialCards);

    setRunning(true);
    try {
      setStepIndex(1);
      setProgressLabel(t.step1);
      const { debateId } = await callStep(accessToken, "create", {});
      setActiveDebateId(debateId);

      const framingRes = await callStep(accessToken, "framing", { debateId });
      const framingText: string = framingRes.framing;
      setFraming(framingText);
      loadHistory();

      setStepIndex(2);
      setProgressLabel(t.step2(participantCount));
      setParticipants((prev) => prev.map((c) => ({ ...c, loading: true })));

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
                    loading: false,
                  }
                : c
            )
          );
          return { index: card.index, label: res.label, text: res.text as string };
        })
      );

      setStepIndex(3);
      setProgressLabel(t.step3);
      const followRes = await callStep(accessToken, "followup", {
        debateId,
        payload: { framing: framingText, replies1: turn1Results },
      });
      const followUpText: string = followRes.followUp;
      setFollowUp(followUpText);

      setStepIndex(4);
      setProgressLabel(t.step4(participantCount));
      setParticipants((prev) => prev.map((c) => ({ ...c, loading: true })));

      const turn2Results = await Promise.all(
        turn1Results.map(async (r1) => {
          const res = await callStep(accessToken, "participant_turn2", {
            debateId,
            payload: {
              participantIndex: r1.index,
              framing: framingText,
              reply1Text: r1.text,
              followUp: followUpText,
            },
          });
          setParticipants((prev) =>
            prev.map((c) =>
              c.index === r1.index
                ? {
                    ...c,
                    modelUsed: res.modelUsed,
                    turn2: res.text,
                    loading: false,
                  }
                : c
            )
          );
          return { label: r1.label, text: res.text as string };
        })
      );

      setStepIndex(5);
      setProgressLabel(t.step5);
      const sumRes = await callStep(accessToken, "summary", {
        debateId,
        payload: {
          framing: framingText,
          replies1: turn1Results,
          followUp: followUpText,
          replies2: turn2Results,
        },
      });
      setSummary(sumRes.summary);
      setProgressLabel(t.doneMsg);
      loadHistory();
    } catch (err: unknown) {
      setParticipants((prev) => prev.map((c) => ({ ...c, loading: false })));
      setErrorMsg(err instanceof Error ? err.message : "Erreur pendant l'orchestration.");
    } finally {
      setRunning(false);
    }
  }

  const langSwitcher = (
    <div className="flex items-center gap-2">
      <label htmlFor="uiLangSelect" className="text-xs text-slate-400">
        {t.uiLangLabel}
      </label>
      <select
        id="uiLangSelect"
        value={uiLang}
        onChange={(e) => handleLangChange(e.target.value as UiLang)}
        className="rounded-lg bg-slate-900 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
      >
        <option value="fr">Français</option>
        <option value="en">English</option>
        <option value="de">Deutsch</option>
        <option value="es">Español</option>
      </select>
    </div>
  );

  if (loadingAuth) {
    return (
      <main className="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <p className="text-slate-400">...</p>
      </main>
    );
  }

  if (!user) {
    return (
      <main className="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <div className="w-full max-w-md rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-6">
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
            <p className="text-xs text-slate-400 mb-3">{t.emailSectionTitle}</p>
            <form onSubmit={signInWithEmail} className="space-y-3">
              <input
                type="email"
                required
                placeholder={t.emailPlaceholder}
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
              />
              <input
                type="password"
                required
                placeholder={t.passwordPlaceholder}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
              />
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
    <main className="min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <div className="max-w-6xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">AI Arena</h1>
            <p className="text-sm text-slate-400">
              {t.connectedAs} {user.email}
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-3">
            {langSwitcher}
            <button
              onClick={signOut}
              className="rounded-lg border border-slate-700 px-3.5 py-1.5 text-sm text-slate-300 hover:bg-slate-900 cursor-pointer"
            >
              {t.logout}
            </button>
          </div>
        </header>

        <section className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          <div className="space-y-6">
            <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h2 className="font-medium text-base">{t.apiKeysTitle}</h2>
                <Link
                  href="/guide-cles"
                  className="text-xs text-indigo-400 hover:text-indigo-300 underline"
                >
                  {t.guideShortLink}
                </Link>
              </div>
              <div>
                <label className="block text-xs text-slate-400 mb-1">
                  {t.geminiKeyLabel}
                </label>
                <input
                  type="password"
                  value={geminiKey}
                  onChange={(e) => setGeminiKey(e.target.value)}
                  placeholder="AIza..."
                  className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="block text-xs text-slate-400 mb-1">
                  {t.openrouterKeyLabel}
                </label>
                <input
                  type="password"
                  value={openrouterKey}
                  onChange={(e) => setOpenrouterKey(e.target.value)}
                  placeholder="sk-or-v1-..."
                  className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
                />
              </div>
              <button
                type="button"
                onClick={saveKeys}
                className="w-full rounded-lg bg-slate-800 hover:bg-slate-700 py-2 text-sm font-medium cursor-pointer"
              >
                {t.saveKeysBtn}
              </button>
              {authMessage && <p className="text-xs text-emerald-400">{authMessage}</p>}
            </div>

            <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-3">
              <h2 className="font-medium text-base">{t.historyTitle}</h2>
              {history.length === 0 ? (
                <p className="text-xs text-slate-400">{t.noHistory}</p>
              ) : (
                <ul className="space-y-2">
                  {history.map((item) => {
                    const isSelected = activeDebateId === item.id;
                    return (
                      <li
                        key={item.id}
                        className={`flex items-start justify-between gap-2 rounded-lg border p-3 text-xs transition ${
                          isSelected
                            ? "bg-indigo-950/40 border-indigo-600/70"
                            : "bg-slate-950 border-slate-800 hover:border-slate-700 hover:bg-slate-900/70"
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
                          <p className="text-slate-400">
                            {t.statusLabel} : {item.status} · {t.clickToLoad}
                          </p>
                        </button>
                        <button
                          type="button"
                          onClick={() => deleteDebate(item.id)}
                          disabled={running}
                          title="Supprimer ce débat"
                          aria-label="Supprimer ce débat"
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
              className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-4"
            >
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h2 className="font-medium text-base">{t.newTopicTitle}</h2>
                <div className="flex items-center gap-2">
                  <label htmlFor="participantCount" className="text-xs text-slate-400">
                    {t.participantsLabel}
                  </label>
                  <select
                    id="participantCount"
                    value={participantCount}
                    onChange={(e) => setParticipantCount(Number(e.target.value))}
                    disabled={running}
                    className="rounded-lg bg-slate-950 border border-slate-700 px-2.5 py-1 text-xs text-slate-100"
                  >
                    {[2, 3, 4, 5].map((n) => (
                      <option key={n} value={n}>
                        {t.participantsOption(n)}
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
                className="w-full rounded-lg bg-slate-950 border border-slate-800 p-3 text-sm"
              />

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
                    className="w-full rounded-lg bg-slate-950 border border-slate-800 px-2.5 py-1.5 text-xs text-slate-100"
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
                    className="w-full rounded-lg bg-slate-950 border border-slate-800 px-2.5 py-1.5 text-xs text-slate-100"
                  >
                    <option value={15000}>15s</option>
                    <option value={25000}>25s</option>
                    <option value={45000}>45s</option>
                    <option value={60000}>60s</option>
                  </select>
                </div>
              </div>

              <div className="space-y-2.5 border-t border-slate-800/80 pt-3">
                <label htmlFor="modelMode" className="block text-xs text-slate-400">
                  {t.modelModeLabel}
                </label>
                <select
                  id="modelMode"
                  value={modelSelectionMode}
                  onChange={(e) =>
                    setModelSelectionMode(e.target.value as "auto" | "manual")
                  }
                  disabled={running}
                  className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
                >
                  <option value="auto">{t.modelModeAuto}</option>
                  <option value="manual">{t.modelModeManual}</option>
                </select>

                {modelSelectionMode === "manual" && (
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5 pt-1">
                    {Array.from({ length: participantCount }, (_, idx) => {
                      const label = `LLM #${idx + 1}`;
                      return (
                        <div key={idx}>
                          <label className="block text-[11px] text-slate-400 mb-1">
                            {t.participantModelLabel(label)}
                          </label>
                          <select
                            value={selectedModels[idx] || FREE_MODELS[0]}
                            onChange={(e) => updateParticipantModel(idx, e.target.value)}
                            disabled={running}
                            className="w-full rounded-lg bg-slate-950 border border-slate-800 px-2.5 py-1.5 text-xs text-slate-100"
                          >
                            {FREE_MODELS.map((m) => (
                              <option key={m} value={m}>
                                {m}
                              </option>
                            ))}
                          </select>
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>

              <button
                type="submit"
                disabled={running}
                className="rounded-lg bg-indigo-600 hover:bg-indigo-500 disabled:opacity-50 px-5 py-2.5 text-sm font-medium cursor-pointer"
              >
                {running ? t.runningBtn : t.launchBtn}
              </button>

              {(running || progressLabel) && (
                <div className="space-y-2 pt-1">
                  <div className="flex items-center justify-between text-xs text-indigo-300">
                    <span>{progressLabel}</span>
                    <span>{Math.round((stepIndex / 5) * 100)}%</span>
                  </div>
                  <div className="w-full h-2 rounded-full bg-slate-800 overflow-hidden">
                    <div
                      className="h-full bg-indigo-500 transition-all duration-300"
                      style={{ width: `${(stepIndex / 5) * 100}%` }}
                    />
                  </div>
                </div>
              )}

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
              <div className="rounded-xl border border-indigo-900/60 bg-slate-900 p-5 space-y-2">
                <h3 className="text-xs uppercase tracking-wider text-indigo-400 font-semibold">
                  {t.framingTitle}
                </h3>
                <p className="text-sm whitespace-pre-line">{framing}</p>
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
                      className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-3"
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
                          <p className="text-[11px] uppercase tracking-wider text-slate-400">
                            {t.turn1Label}
                          </p>
                          <p className="text-sm whitespace-pre-line">{card.turn1}</p>
                        </div>
                      ) : (
                        <p className="text-xs text-slate-500 italic">{t.waitingTurn1}</p>
                      )}

                      {card.turn2 && (
                        <div className="border-t border-slate-800 pt-2.5 space-y-1">
                          <p className="text-[11px] uppercase tracking-wider text-amber-300/90">
                            {t.turn2Label}
                          </p>
                          <p className="text-sm whitespace-pre-line">{card.turn2}</p>
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            )}

            {followUp && (
              <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-2">
                <h3 className="text-xs uppercase tracking-wider text-amber-300 font-semibold">
                  {t.followUpTitle}
                </h3>
                <p className="text-sm whitespace-pre-line">{followUp}</p>
              </div>
            )}

            {summary && (
              <div className="rounded-xl border border-emerald-900/60 bg-slate-900 p-5 space-y-2">
                <h3 className="text-xs uppercase tracking-wider text-emerald-400 font-semibold">
                  {t.summaryTitle}
                </h3>
                <p className="text-sm whitespace-pre-line">{summary}</p>
              </div>
            )}
          </div>
        </section>
      </div>
    </main>
  );
}