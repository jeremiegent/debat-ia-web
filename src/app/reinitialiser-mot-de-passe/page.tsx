"use client";

import { useDbTranslations } from "@/lib/i18n-db";

import { ArenaBackdrop } from "@/components/ArenaBackdrop";
import { ArenaHeader } from "@/components/ArenaHeader";
import { PageFooter } from "@/components/PageFooter";




import { useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

export default function ResetPasswordPage() {
  const supabase = createClient();

  const [uiLang, setUiLang] = useState<string>("fr");
  const { tr: trDb, availableLangs: dbLangs } = useDbTranslations(uiLang);
  const [newPassword, setNewPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [readyForReset, setReadyForReset] = useState(false);
  const [checkingSession, setCheckingSession] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const t = (((UI_TEXT as Record<string, any>)[uiLang]) ?? (UI_TEXT as Record<string, any>)["fr"] ?? Object.values(UI_TEXT as Record<string, any>)[0]);

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as string | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }

    supabase.auth.getSession().then(({ data }) => {
      if (data.session) {
        setReadyForReset(true);
      }
      setCheckingSession(false);
    });

    const { data: listener } = supabase.auth.onAuthStateChange((event, session) => {
      if (event === "PASSWORD_RECOVERY" || Boolean(session)) {
        setReadyForReset(true);
        setErrorMsg(null);
      }
      setCheckingSession(false);
    });

    return () => {
      listener.subscription.unsubscribe();
    };
  }, []);

  async function handleUpdatePassword(e: React.FormEvent) {
    e.preventDefault();
    setErrorMsg(null);
    setSuccessMsg(null);

    if (newPassword.length < 6) {
      setErrorMsg(t.passwordTooShortErr);
      return;
    }
    if (newPassword !== confirmPassword) {
      setErrorMsg(t.passwordMismatchErr);
      return;
    }

    setSubmitting(true);
    try {
      const { error } = await supabase.auth.updateUser({
        password: newPassword,
      });
      if (error) {
        setErrorMsg(error.message);
        return;
      }
      setSuccessMsg(t.passwordUpdatedMsg);
      setNewPassword("");
      setConfirmPassword("");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
      <ArenaBackdrop />
      <ArenaHeader lang={uiLang} onLangChange={(next) => { const v = next as string; setUiLang(v); if (typeof window !== "undefined") window.localStorage.setItem("debat_ui_lang", v); }} />
      <div className="w-full max-w-md rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-6">
        <div className="flex items-start justify-between gap-2">
          <div>
            <h1 className="text-xl font-semibold">{t.resetPageTitle}</h1>
            <p className="text-sm text-slate-400 mt-1">{t.resetPageSubtitle}</p>
          </div>
          <Link
            href="/"
            className="text-xs text-indigo-400 hover:text-indigo-300 underline shrink-0"
          >
            {t.backToArena}
          </Link>
        </div>

        {checkingSession ? (
          <p className="text-sm text-slate-400">...</p>
        ) : !readyForReset && !successMsg ? (
          <div className="space-y-4">
            <p className="text-xs text-rose-300 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
              {t.resetInvalidSessionErr}
            </p>
            <Link
              href="/"
              className="inline-block rounded-lg bg-indigo-600 hover:bg-indigo-500 px-4 py-2 text-sm font-medium"
            >
              {t.cancelResetBtn}
            </Link>
          </div>
        ) : (
          <form onSubmit={handleUpdatePassword} className="space-y-4">
            <div>
              <label
                htmlFor="newPasswordInput"
                className="block text-xs text-slate-400 mb-1"
              >
                {t.newPasswordLabel}
              </label>
              <input
                id="newPasswordInput"
                type="password"
                required
                minLength={6}
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                placeholder={t.passwordPlaceholder}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
              />
            </div>

            <div>
              <label
                htmlFor="confirmPasswordInput"
                className="block text-xs text-slate-400 mb-1"
              >
                {t.confirmPasswordLabel}
              </label>
              <input
                id="confirmPasswordInput"
                type="password"
                required
                minLength={6}
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
                placeholder={t.passwordPlaceholder}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-sm"
              />
            </div>

            <button
              type="submit"
              disabled={submitting}
              className="w-full rounded-lg bg-indigo-600 hover:bg-indigo-500 disabled:opacity-50 py-2.5 text-sm font-medium cursor-pointer"
            >
              {t.updatePasswordBtn}
            </button>
          </form>
        )}

        {successMsg && (
          <div className="space-y-3 rounded-lg bg-emerald-950/40 border border-emerald-800/50 p-3.5 text-xs text-emerald-300">
            <p>{successMsg}</p>
            <Link
              href="/"
              className="inline-block font-medium text-emerald-200 underline"
            >
              {t.backToArena}
            </Link>
          </div>
        )}

        {errorMsg && (
          <p className="text-xs text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
            {errorMsg}
          </p>
        )}
      </div>
      <PageFooter pageKey="reset-pw" lang={uiLang} />
    </main>
  );
}







