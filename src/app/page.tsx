"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import type { User } from "@supabase/supabase-js";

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

  const [user, setUser] = useState<User | null>(null);
  const [loadingAuth, setLoadingAuth] = useState(true);

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [authMessage, setAuthMessage] = useState<string | null>(null);

  const [geminiKey, setGeminiKey] = useState("");
  const [openrouterKey, setOpenrouterKey] = useState("");

  const [participantCount, setParticipantCount] = useState<number>(3);
  const [topic, setTopic] = useState("");
  const [running, setRunning] = useState(false);
  const [progressLabel, setProgressLabel] = useState<string | null>(null);
  const [stepIndex, setStepIndex] = useState<number>(0);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const [activeDebateId, setActiveDebateId] = useState<string | null>(null);
  const [framing, setFraming] = useState<string | null>(null);
  const [participants, setParticipants] = useState<ParticipantCard[]>([]);
  const [followUp, setFollowUp] = useState<string | null>(null);
  const [summary, setSummary] = useState<string | null>(null);

  const [history, setHistory] = useState<DebateRecord[]>([]);

  useEffect(() => {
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
    setProgressLabel(null);
    setStepIndex(0);

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg("Session expirée, reconnecte-toi.");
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
        setErrorMsg(data.error || "Impossible de charger ce débat.");
        return;
      }

      const msgs: StoredMessage[] = data.messages || [];
      const orchMsgs = msgs.filter((m) => m.speaker_role === "orchestrator");
      setActiveDebateId(item.id);
      setTopic(item.topic);
      setFraming(orchMsgs[0]?.content ?? null);
      setFollowUp(orchMsgs[1]?.content ?? null);
      setSummary(item.consensus_summary ?? null);

      // Reconstruit les cartes participants depuis les messages stockés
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
      setErrorMsg("Erreur réseau lors du chargement du débat.");
    }
  }

  function saveKeys() {
    localStorage.setItem("debat_gemini_key", geminiKey.trim());
    localStorage.setItem("debat_openrouter_key", openrouterKey.trim());
    setAuthMessage("Clés API enregistrées dans ton navigateur.");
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
    setAuthMessage(
      error ? error.message : "Compte créé. Vérifie ta boîte mail si nécessaire."
    );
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
        ...extra,
      }),
    });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.error || `Erreur à l'étape ${step}`);
    }
    return data;
  }

  async function startDebate(e: React.FormEvent) {
    e.preventDefault();
    setErrorMsg(null);
    setFraming(null);
    setFollowUp(null);
    setSummary(null);
    setActiveDebateId(null);
    setStepIndex(0);

    if (!topic.trim()) {
      setErrorMsg("Saisis un sujet à faire débattre.");
      return;
    }
    if (!geminiKey.trim() || !openrouterKey.trim()) {
      setErrorMsg(
        "Renseigne et enregistre tes clés Gemini et OpenRouter d'abord (consulte le guide si besoin)."
      );
      return;
    }

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg("Session expirée, reconnecte-toi.");
      return;
    }

    const initialCards: ParticipantCard[] = Array.from(
      { length: participantCount },
      (_, idx) => ({
        index: idx,
        label: `Participant ${String.fromCharCode(65 + idx)}`,
        modelUsed: "en attente...",
        turn1: null,
        turn2: null,
        loading: true,
      })
    );
    setParticipants(initialCards);

    setRunning(true);
    try {
      // Étape 1 : Cadrage
      setStepIndex(1);
      setProgressLabel("1/5 — Création du débat et cadrage par Gemini...");
      const { debateId } = await callStep(accessToken, "create", {});
      setActiveDebateId(debateId);

      const framingRes = await callStep(accessToken, "framing", { debateId });
      const framingText: string = framingRes.framing;
      setFraming(framingText);
      loadHistory();

      // Étape 2 : Tour 1 en parallèle (affichage dès arrivée de chaque réponse)
      setStepIndex(2);
      setProgressLabel(
        `2/5 — Tour 1 en parallèle (${participantCount} participants)...`
      );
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

      // Étape 3 : Relance critique de Gemini
      setStepIndex(3);
      setProgressLabel("3/5 — Gemini analyse les perspectives et prépare la relance...");
      const followRes = await callStep(accessToken, "followup", {
        debateId,
        payload: { framing: framingText, replies1: turn1Results },
      });
      const followUpText: string = followRes.followUp;
      setFollowUp(followUpText);

      // Étape 4 : Tour 2 en parallèle (affichage dès arrivée de chaque réponse)
      setStepIndex(4);
      setProgressLabel(
        `4/5 — Tour 2 en parallèle (${participantCount} participants)...`
      );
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

      // Étape 5 : Synthèse finale
      setStepIndex(5);
      setProgressLabel("5/5 — Rédaction de la synthèse et de l'état du consensus...");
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
      setProgressLabel("Débat terminé et archivé.");
      loadHistory();
    } catch (err: unknown) {
      setParticipants((prev) => prev.map((c) => ({ ...c, loading: false })));
      setErrorMsg(err instanceof Error ? err.message : "Erreur pendant l'orchestration.");
    } finally {
      setRunning(false);
    }
  }

  if (loadingAuth) {
    return (
      <main className="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <p className="text-slate-400">Chargement de la session...</p>
      </main>
    );
  }

  if (!user) {
    return (
      <main className="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <div className="w-full max-w-md rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-6">
          <div>
            <h1 className="text-2xl font-semibold">Arène de Débat Multi-IA</h1>
            <p className="text-sm text-slate-400 mt-1">
              Connecte-toi pour lancer et archiver des confrontations argumentées entre modèles.
            </p>
          </div>
          <button
            onClick={signInWithGoogle}
            className="w-full rounded-lg bg-white text-slate-950 font-medium py-2.5 px-4 hover:bg-slate-200 transition cursor-pointer"
          >
            Continuer avec Google
          </button>
          <div className="border-t border-slate-800 pt-4">
            <p className="text-xs text-slate-400 mb-3">Ou avec un compte e-mail gratuit :</p>
            <form onSubmit={signInWithEmail} className="space-y-3">
              <input
                type="email"
                required
                placeholder="adresse@exemple.com"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
              />
              <input
                type="password"
                required
                placeholder="Mot de passe"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
              />
              <div className="flex gap-2">
                <button
                  type="submit"
                  className="flex-1 rounded-lg bg-indigo-600 hover:bg-indigo-500 py-2 text-sm font-medium cursor-pointer"
                >
                  Connexion
                </button>
                <button
                  type="button"
                  onClick={signUpWithEmail}
                  className="flex-1 rounded-lg bg-slate-800 hover:bg-slate-700 py-2 text-sm font-medium cursor-pointer"
                >
                  Créer un compte
                </button>
              </div>
            </form>
          </div>
          <div className="pt-2 border-t border-slate-800 text-center">
            <Link
              href="/guide-cles"
              className="text-xs text-indigo-400 hover:text-indigo-300 underline"
            >
              Comment créer gratuitement ses clés API Gemini et OpenRouter ?
            </Link>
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
            <h1 className="text-2xl font-semibold">Arène de Débat Multi-IA</h1>
            <p className="text-sm text-slate-400">Connecté en tant que {user.email}</p>
          </div>
          <div className="flex items-center gap-3">
            <Link
              href="/guide-cles"
              className="rounded-lg border border-indigo-700/60 bg-indigo-950/40 px-3.5 py-1.5 text-sm text-indigo-300 hover:bg-indigo-900/50 transition"
            >
              Guide clés API gratuites
            </Link>
            <button
              onClick={signOut}
              className="rounded-lg border border-slate-700 px-3.5 py-1.5 text-sm text-slate-300 hover:bg-slate-900 cursor-pointer"
            >
              Déconnexion
            </button>
          </div>
        </header>

        <section className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          {/* Colonne gauche : Clés API + Débats cliquables */}
          <div className="space-y-6">
            <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h2 className="font-medium text-base">Mes clés API gratuites</h2>
                <Link
                  href="/guide-cles"
                  className="text-xs text-indigo-400 hover:text-indigo-300 underline"
                >
                  Aide pas à pas
                </Link>
              </div>
              <div>
                <label className="block text-xs text-slate-400 mb-1">
                  Clé Google AI Studio (Gemini)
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
                <label className="block text-xs text-slate-400 mb-1">Clé OpenRouter</label>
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
                Enregistrer les clés
              </button>
              {authMessage && <p className="text-xs text-emerald-400">{authMessage}</p>}
            </div>

            <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-3">
              <h2 className="font-medium text-base">Débats enregistrés</h2>
              {history.length === 0 ? (
                <p className="text-xs text-slate-400">Aucun débat enregistré pour le moment.</p>
              ) : (
                <ul className="space-y-2">
                  {history.map((item) => {
                    const isSelected = activeDebateId === item.id;
                    return (
                      <li key={item.id}>
                        <button
                          type="button"
                          onClick={() => openSavedDebate(item)}
                          className={`w-full text-left rounded-lg border p-3 text-xs space-y-1 transition cursor-pointer ${
                            isSelected
                              ? "bg-indigo-950/40 border-indigo-600/70"
                              : "bg-slate-950 border-slate-800 hover:border-slate-700 hover:bg-slate-900/70"
                          }`}
                        >
                          <p className="font-medium text-slate-200 line-clamp-2">
                            {item.topic}
                          </p>
                          <p className="text-slate-400">
                            Statut : {item.status} · Cliquer pour charger
                          </p>
                        </button>
                      </li>
                    );
                  })}
                </ul>
              )}
            </div>
          </div>

          {/* Colonne droite : Paramètres de débat et résultats parallèles */}
          <div className="lg:col-span-2 space-y-6">
            <form
              onSubmit={startDebate}
              className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-4"
            >
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h2 className="font-medium text-base">Nouvelle idée ou problématique</h2>
                <div className="flex items-center gap-2">
                  <label htmlFor="participantCount" className="text-xs text-slate-400">
                    Participants :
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
                        {n} modèles (parallèle)
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <textarea
                rows={3}
                value={topic}
                onChange={(e) => setTopic(e.target.value)}
                placeholder="Ex. : Le libre arbitre est-il compatible avec le déterminisme biologique ?"
                className="w-full rounded-lg bg-slate-950 border border-slate-800 p-3 text-sm"
              />
              <button
                type="submit"
                disabled={running}
                className="rounded-lg bg-indigo-600 hover:bg-indigo-500 disabled:opacity-50 px-5 py-2.5 text-sm font-medium cursor-pointer"
              >
                {running ? "Orchestration en cours..." : "Lancer le débat"}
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

              {errorMsg && (
                <p className="text-sm text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
                  {errorMsg}
                </p>
              )}
            </form>

            {framing && (
              <div className="rounded-xl border border-indigo-900/60 bg-slate-900 p-5 space-y-2">
                <h3 className="text-xs uppercase tracking-wider text-indigo-400 font-semibold">
                  1. Problématique posée par Gemini
                </h3>
                <p className="text-sm whitespace-pre-line">{framing}</p>
              </div>
            )}

            {participants.length > 0 && (
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {participants.map((card) => {
                  const llmTitle =
                    card.modelUsed && card.modelUsed !== "auto..." && card.modelUsed !== "en attente..."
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
                  Relance critique du Chef d&apos;orchestre
                </h3>
                <p className="text-sm whitespace-pre-line">{followUp}</p>
              </div>
            )}

            {summary && (
              <div className="rounded-xl border border-emerald-900/60 bg-slate-900 p-5 space-y-2">
                <h3 className="text-xs uppercase tracking-wider text-emerald-400 font-semibold">
                  Rapport de synthèse et état du consensus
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