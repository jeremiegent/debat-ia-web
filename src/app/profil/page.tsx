"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";

export default function ProfilPage() {
  const supabase = createClient();

  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const [geminiKey, setGeminiKey] = useState("");
  const [openrouterKey, setOpenrouterKey] = useState("");
  const [tokenBudget, setTokenBudget] = useState<number>(100000);
  const [tokensUsed, setTokensUsed] = useState<number>(0);
  const [savedMsg, setSavedMsg] = useState<string | null>(null);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [userEmail, setUserEmail] = useState<string | null>(null);

  async function syncFromSupabase(accessToken?: string) {
    setErrorMsg(null);
    let token = accessToken;
    if (!token) {
      const { data: sessionData } = await supabase.auth.getSession();
      token = sessionData.session?.access_token;
    }
    if (!token) return;

    const res = await fetch("/api/keys", {
      headers: { Authorization: `Bearer ${token}` },
      cache: "no-store",
    });
    const data = await res.json();
    if (!res.ok) {
      setErrorMsg(
        data.error || "Erreur lors du chargement des clés depuis Supabase."
      );
      return;
    }

    const gKey = data.geminiKey || "";
    const oKey = data.openrouterKey || "";
    setGeminiKey(gKey);
    setOpenrouterKey(oKey);
    localStorage.setItem("debat_gemini_key", gKey);
    localStorage.setItem("debat_openrouter_key", oKey);

    if (typeof data.tokenBudget === "number" && data.tokenBudget > 0) {
      setTokenBudget(data.tokenBudget);
      localStorage.setItem("debat_token_budget", String(data.tokenBudget));
    }
    if (typeof data.tokensUsed === "number" && data.tokensUsed >= 0) {
      setTokensUsed(data.tokensUsed);
      localStorage.setItem("debat_tokens_used", String(data.tokensUsed));
    }
  }

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }

    supabase.auth.getSession().then(({ data }) => {
      const session = data.session;
      setUserEmail(session?.user?.email ?? null);
      if (session?.access_token) {
        syncFromSupabase(session.access_token);
      }
    });

    const { data: listener } = supabase.auth.onAuthStateChange((_event, session) => {
      setUserEmail(session?.user?.email ?? null);
      if (session?.access_token) {
        syncFromSupabase(session.access_token);
      } else {
        setGeminiKey("");
        setOpenrouterKey("");
        setTokenBudget(100000);
        setTokensUsed(0);
      }
    });

    return () => {
      listener.subscription.unsubscribe();
    };
  }, []);

  const t = UI_TEXT[uiLang];
  const tokensRemaining = Math.max(0, tokenBudget - tokensUsed);

  async function handleSaveAll(e: React.FormEvent) {
    e.preventDefault();
    setErrorMsg(null);
    setSavedMsg(null);

    const cleanGemini = geminiKey.trim();
    const cleanOpenRouter = openrouterKey.trim();
    const cleanBudget = Math.max(1000, tokenBudget);

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;

    if (!accessToken) {
      setErrorMsg(t.errSessionExpired);
      return;
    }

    const res = await fetch("/api/keys", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${accessToken}`,
      },
      body: JSON.stringify({
        geminiKey: cleanGemini,
        openrouterKey: cleanOpenRouter,
        tokenBudget: cleanBudget,
        tokensUsed,
      }),
    });

    const data = await res.json();
    if (!res.ok) {
      setErrorMsg(data.error || "Erreur lors du chiffrement / enregistrement.");
      return;
    }

    localStorage.setItem("debat_gemini_key", cleanGemini);
    localStorage.setItem("debat_openrouter_key", cleanOpenRouter);
    localStorage.setItem("debat_token_budget", String(cleanBudget));
    localStorage.setItem("debat_tokens_used", String(tokensUsed));
    setSavedMsg(t.profileSavedMsg);
  }

  async function handleResetCounter() {
    setErrorMsg(null);
    setSavedMsg(null);
    setTokensUsed(0);
    localStorage.setItem("debat_tokens_used", "0");

    const { data: sessionData } = await supabase.auth.getSession();
    const accessToken = sessionData.session?.access_token;
    if (accessToken) {
      const res = await fetch("/api/keys", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${accessToken}`,
        },
        body: JSON.stringify({ tokensUsed: 0 }),
      });
      const data = await res.json();
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur lors de la réinitialisation.");
        return;
      }
    }

    setSavedMsg(t.profileSavedMsg);
  }

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-3xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">{t.profileTitle}</h1>
            <p className="text-sm text-slate-400 mt-1">
              {userEmail ? `${t.connectedAs} ${userEmail}` : t.profileSubtitle}
            </p>
          </div>
          <div className="flex items-center gap-3">
            <Link
              href="/documentation"
              className="text-xs text-slate-300 hover:text-white underline"
            >
              {t.docLink}
            </Link>
            <Link
              href="/guide-cles"
              className="text-xs text-indigo-400 hover:text-indigo-300 underline"
            >
              {t.guideShortLink}
            </Link>
            <Link
              href="/"
              className="rounded-lg border border-slate-700 bg-slate-900/90 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-800 transition"
            >
              {t.backToArena}
            </Link>
          </div>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-6 space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h2 className="text-base font-semibold text-indigo-300">
              {t.tokensRemainingLabel} / {t.tokensUsedLabel}
            </h2>
            <button
              type="button"
              onClick={handleResetCounter}
              className="rounded-lg border border-slate-700 px-3 py-1 text-xs text-slate-300 hover:bg-slate-800 cursor-pointer"
            >
              {t.resetTokenCounterBtn}
            </button>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 text-xs">
            <div className="rounded-lg bg-slate-950/90 border border-slate-800 p-3.5">
              <p className="text-slate-400">{t.tokenBudgetLabel}</p>
              <p className="text-lg font-semibold text-slate-100 mt-1">
                {tokenBudget.toLocaleString()}
              </p>
            </div>
            <div className="rounded-lg bg-slate-950/90 border border-slate-800 p-3.5">
              <p className="text-slate-400">{t.tokensUsedLabel}</p>
              <p className="text-lg font-semibold text-amber-300 mt-1">
                {tokensUsed.toLocaleString()}
              </p>
            </div>
            <div className="rounded-lg bg-slate-950/90 border border-slate-800 p-3.5">
              <p className="text-slate-400">{t.tokensRemainingLabel}</p>
              <p className="text-lg font-semibold text-emerald-400 mt-1">
                {tokensRemaining.toLocaleString()}
              </p>
            </div>
          </div>
        </section>

        <form
          onSubmit={handleSaveAll}
          className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-6 space-y-5"
        >
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex items-center gap-2.5">
              <h2 className="text-base font-semibold">{t.apiKeysTitle}</h2>
              <span className="text-[11px] px-2.5 py-0.5 rounded-full bg-emerald-950/60 text-emerald-300 border border-emerald-800/60">
                {t.encryptionBadge}
              </span>
            </div>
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
              className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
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
              className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
            />
          </div>

          <div>
            <label htmlFor="tokenBudgetInput" className="block text-xs text-slate-400 mb-1">
              {t.tokenBudgetLabel}
            </label>
            <input
              id="tokenBudgetInput"
              type="number"
              min={1000}
              step={5000}
              value={tokenBudget}
              onChange={(e) => setTokenBudget(Number(e.target.value) || 100000)}
              className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
            />
          </div>

          <button
            type="submit"
            className="rounded-lg bg-indigo-600 hover:bg-indigo-500 px-5 py-2.5 text-sm font-medium cursor-pointer"
          >
            {t.saveProfileBtn}
          </button>

          {savedMsg && <p className="text-xs text-emerald-400">{savedMsg}</p>}
          {errorMsg && <p className="text-xs text-rose-400">{errorMsg}</p>}
        </form>
      </div>
    </main>
  );
}