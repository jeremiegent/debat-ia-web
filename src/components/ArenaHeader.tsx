"use client";

import React, { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";
import { useDbTranslations } from "@/lib/i18n-db";

export function ArenaHeader({
  lang,
  onLangChange,
}: {
  lang?: string;
  onLangChange?: (nextLang: string) => void;
}) {
  const pathname = usePathname();
  const router = useRouter();
  const [selectedLang, setSelectedLang] = useState<string>(typeof lang === "string" ? lang : "");
  const [userEmail, setUserEmail] = useState<string | null>(null);
  const [signingOut, setSigningOut] = useState(false);
  const [docsOpen, setDocsOpen] = useState(false);
  const closeTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const { lang: effectiveLang, availableLangs, tr } = useDbTranslations(selectedLang || lang);

  useEffect(() => {
    if (typeof lang === "string" && lang.trim().length > 0) {
      setSelectedLang(lang.trim());
      return;
    }
    if (typeof window !== "undefined") {
      const stored = window.localStorage.getItem("debat_ui_lang");
      if (stored && stored.trim().length > 0) {
        setSelectedLang(stored.trim());
      }
    }
  }, [lang]);

  useEffect(() => {
    if (!selectedLang && availableLangs.length > 0) {
      setSelectedLang(availableLangs[0].code);
    }
  }, [selectedLang, availableLangs]);

  function openDocsMenu() {
    if (closeTimerRef.current) {
      clearTimeout(closeTimerRef.current);
      closeTimerRef.current = null;
    }
    setDocsOpen(true);
  }

  function scheduleCloseDocsMenu() {
    if (closeTimerRef.current) {
      clearTimeout(closeTimerRef.current);
    }
    closeTimerRef.current = setTimeout(() => {
      setDocsOpen(false);
    }, 180);
  }

  useEffect(() => {
    return () => {
      if (closeTimerRef.current) clearTimeout(closeTimerRef.current);
    };
  }, []);

  useEffect(() => {
    let active = true;
    const supabase = createClient();
    supabase.auth.getUser().then(({ data }) => {
      if (!active) return;
      setUserEmail(data?.user?.email ?? null);
    });
    const { data: authSub } = supabase.auth.onAuthStateChange((_event, session) => {
      if (!active) return;
      setUserEmail(session?.user?.email ?? null);
    });
    return () => {
      active = false;
      authSub?.subscription?.unsubscribe();
    };
  }, []);

  function handleSelectLang(next: string) {
    setSelectedLang(next);
    if (typeof window !== "undefined") {
      window.localStorage.setItem("debat_ui_lang", next);
    }
    if (onLangChange) {
      onLangChange(next);
    }
  }

  async function handleLogout() {
    if (signingOut) return;
    setSigningOut(true);
    try {
      const supabase = createClient();
      await supabase.auth.signOut();
      router.push("/");
      router.refresh();
    } finally {
      setSigningOut(false);
    }
  }

  const arenaActive = pathname === "/";
  const hofActive = pathname?.startsWith("/hall-of-fame");
  const docsActive = pathname?.startsWith("/documentation") || pathname?.startsWith("/guide-cles");
  const profileActive = pathname?.startsWith("/profil");

  return (
    <header className="relative z-20 mx-auto mb-6 flex w-full max-w-6xl flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-800/80 bg-slate-900/85 px-4 py-3 backdrop-blur-md">
      <nav aria-label="Primary" className="flex flex-wrap items-center gap-1.5">
        <Link
          href="/"
          className={
            arenaActive
              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"
              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"
          }
        >
          {tr("nav.arena")}
        </Link>

        <Link
          href="/hall-of-fame"
          className={
            hofActive
              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"
              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"
          }
        >
          {tr("nav.hall_of_fame")}
        </Link>

        <div
          className="relative"
          onMouseEnter={openDocsMenu}
          onMouseLeave={scheduleCloseDocsMenu}
        >
          <div className="flex items-center">
            <Link
              href="/documentation"
              onClick={() => setDocsOpen(false)}
              className={
                docsActive
                  ? "rounded-l-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"
                  : "rounded-l-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"
              }
            >
              {tr("nav.documentation")}
            </Link>
            <button
              type="button"
              aria-expanded={docsOpen}
              onClick={() => setDocsOpen((prev) => !prev)}
              className={
                docsActive
                  ? "rounded-r-lg border-y border-r border-indigo-500/50 bg-indigo-500/20 px-2 py-1.5 text-xs text-white"
                  : "rounded-r-lg px-2 py-1.5 text-xs text-slate-300 hover:bg-slate-800/80 hover:text-white"
              }
            >
              {tr("nav.submenu_toggle")}
            </button>
          </div>

          {docsOpen && (
            <div
              onMouseEnter={openDocsMenu}
              onMouseLeave={scheduleCloseDocsMenu}
              className="absolute left-0 top-full z-30 pt-1.5"
            >
              <div className="min-w-48 rounded-xl border border-slate-700/80 bg-slate-900/95 p-1.5 shadow-2xl backdrop-blur-md">
                <Link
                  href="/documentation"
                  onClick={() => setDocsOpen(false)}
                  className="block rounded-lg px-3 py-2 text-xs font-medium text-slate-100 hover:bg-slate-800"
                >
                  {tr("nav.documentation")}
                </Link>
                <Link
                  href="/guide-cles"
                  onClick={() => setDocsOpen(false)}
                  className="block rounded-lg px-3 py-2 text-xs font-medium text-indigo-200 hover:bg-slate-800"
                >
                  {tr("nav.keys_guide")}
                </Link>
              </div>
            </div>
          )}
        </div>

        <Link
          href="/profil"
          className={
            profileActive
              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"
              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"
          }
        >
          {tr("nav.profile")}
        </Link>
      </nav>

      <div className="flex flex-wrap items-center gap-2.5">
        <label htmlFor="sharedUiLangSelect" className="sr-only">
          {tr("nav.language")}
        </label>
        <select
          id="sharedUiLangSelect"
          value={effectiveLang}
          onChange={(e) => handleSelectLang(e.target.value)}
          className="rounded-lg border border-slate-700 bg-slate-950/90 px-2.5 py-1.5 text-xs text-slate-100 focus:border-indigo-500 focus:outline-none"
        >
          {availableLangs.map((item) => (
            <option key={item.code} value={item.code}>
              {item.label}
            </option>
          ))}
        </select>

        {userEmail && (
          <span className="max-w-48 truncate rounded-lg border border-slate-800 bg-slate-950/80 px-2.5 py-1.5 text-xs text-slate-200" title={userEmail}>
            {userEmail}
          </span>
        )}

        <button
          type="button"
          onClick={handleLogout}
          disabled={signingOut}
          className="rounded-lg border border-rose-500/40 bg-rose-950/30 px-3 py-1.5 text-xs font-medium text-rose-200 hover:bg-rose-900/40 disabled:opacity-50"
        >
          {tr("nav.logout")}
        </button>
      </div>
    </header>
  );
}
