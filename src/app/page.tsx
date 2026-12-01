"use client";

import { useEffect, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import type { User } from "@supabase/supabase-js";

interface DebateRecord {
  id: string;
  topic: string;
  status: string;
  consensus_summary: string | null;
  created_at: string;
}

interface ParticipantReply {
  modelUsed: string;
  text: string;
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

  const [topic, setTopic] = useState("");
  const [running, setRunning] = useState(false);
  const [progressLabel, setProgressLabel] = useState<string | null>(null);
  const [stepIndex, setStepIndex] = useState<number>(0);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const [framing, setFraming] = useState<string | null>(null);
  const [repA1, setRepA1] = useState<ParticipantReply | null>(null);
  const [repB1, setRepB1] = useState<ParticipantReply | null>(null);
  const [followUp, setFollowUp] = useState<string | null>(null);
  const [repA2, setRepA2] = useState<ParticipantReply | null>(null);
  const [repB2, setRepB2] = useState<ParticipantReply | null>(null);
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
      .limit(10);
    if (data) setHistory(data);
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
    setSummary(null);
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
    setRepA1(null);
    setRepB1(null);
    setFollowUp(null);
    setRepA2(null);
    setRepB2(null);
    setSummary(null);
    setStepIndex(0);

    if (!topic.trim()) {
      setErrorMsg("Saisis un sujet à faire débattre.");
      return;
    }
    if (!geminiKey.trim() || !openrouterKey.trim()) {
      setErrorMsg("Renseigne et enregistre tes clés Gemini et OpenRouter d'abord.");
      return;
    }

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) {
      setErrorMsg("Session expirée, reconnecte-toi.");
      return;
    }

    setRunning(true);
    try {
      setStepIndex(1);
      setProgressLabel("1/5 — Création du débat et cadrage par Gemini...");
      const { debateId } = await callStep(accessToken, "create", {});
      const framingRes = await callStep(accessToken, "framing", { debateId });
      setFraming(framingRes.framing);
      loadHistory();

      setStepIndex(2);
      setProgressLabel("2/5 — Tour 1 : les participants défendent Thèse et Antithèse...");
      const turn1Res = await callStep(accessToken, "turn1", {
        debateId,
        payload: { framing: framingRes.framing },
      });
      setRepA1(turn1Res.repA1);
      setRepB1(turn1Res.repB1);

      setStepIndex(3);
      setProgressLabel("3/5 — Gemini identifie les failles et prépare la relance...");
      const followRes = await callStep(accessToken, "followup", {
        debateId,
        payload: {
          framing: framingRes.framing,
          repA1: turn1Res.repA1,
          repB1: turn1Res.repB1,
        },
      });
      setFollowUp(followRes.followUp);

      setStepIndex(4);
      setProgressLabel("4/5 — Tour 2 : réponses argumentées à la relance...");
      const turn2Res = await callStep(accessToken, "turn2", {
        debateId,
        payload: {
          framing: framingRes.framing,
          repA1: turn1Res.repA1,
          repB1: turn1Res.repB1,
          followUp: followRes.followUp,
        },
      });
      setRepA2(turn2Res.repA2);
      setRepB2(turn2Res.repB2);

      setStepIndex(5);
      setProgressLabel("5/5 — Rédaction de la synthèse et de l'état du consensus...");
      const sumRes = await callStep(accessToken, "summary", {
        debateId,
        payload: {
          framing: framingRes.framing,
          repA1: turn1Res.repA1,
          repB1: turn1Res.repB1,
          followUp: followRes.followUp,
          repA2: turn2Res.repA2,
          repB2: turn2Res.repB2,
        },
      });
      setSummary(sumRes.summary);
      setProgressLabel("Débat terminé et archivé.");
      loadHistory();
    } catch (err: unknown) {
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
      <div className="max-w-5xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">Arène de Débat Multi-IA</h1>
            <p className="text-sm text-slate-400">Connecté en tant que {user.email}</p>
          </div>
          <button
            onClick={signOut}
            className="rounded-lg border border-slate-700 px-3.5 py-1.5 text-sm text-slate-300 hover:bg-slate-900 cursor-pointer"
          >
            Déconnexion
          </button>
        </header>

        <section className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          <div className="space-y-6">
            <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-3">
              <h2 className="font-medium text-base">Mes clés API gratuites</h2>
              <div>
                <label className="block text-xs text-slate-400 mb-1">Clé Google AI Studio (Gemini)</label>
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
                <ul className="space-y-2.5">
                  {history.map((item) => (
                    <li
                      key={item.id}
                      className="rounded-lg bg-slate-950 border border-slate-800 p-3 text-xs space-y-1"
                    >
                      <p className="font-medium text-slate-200 line-clamp-2">{item.topic}</p>
                      <p className="text-slate-400">Statut : {item.status}</p>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </div>

          <div className="lg:col-span-2 space-y-6">
            <form
              onSubmit={startDebate}
              className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-4"
            >
              <h2 className="font-medium text-base">Nouvelle idée ou problématique</h2>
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

            {(repA1 || repB1) && (
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {repA1 && (
                  <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-2">
                    <h3 className="text-xs font-semibold text-emerald-400">
                      Participant A (Thèse) — {repA1.modelUsed}
                    </h3>
                    <p className="text-sm whitespace-pre-line">{repA1.text}</p>
                    {repA2 && (
                      <div className="border-t border-slate-800 pt-2 mt-2">
                        <p className="text-xs text-slate-400 mb-1">Tour 2 ({repA2.modelUsed}) :</p>
                        <p className="text-sm whitespace-pre-line">{repA2.text}</p>
                      </div>
                    )}
                  </div>
                )}

                {repB1 && (
                  <div className="rounded-xl border border-slate-800 bg-slate-900 p-5 space-y-2">
                    <h3 className="text-xs font-semibold text-amber-400">
                      Participant B (Antithèse) — {repB1.modelUsed}
                    </h3>
                    <p className="text-sm whitespace-pre-line">{repB1.text}</p>
                    {repB2 && (
                      <div className="border-t border-slate-800 pt-2 mt-2">
                        <p className="text-xs text-slate-400 mb-1">Tour 2 ({repB2.modelUsed}) :</p>
                        <p className="text-sm whitespace-pre-line">{repB2.text}</p>
                      </div>
                    )}
                  </div>
                )}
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