"use client";

import { PageFooter } from "@/components/PageFooter";

import { useEffect, useState } from "react";
import Link from "next/link";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

export default function GuideClesPage() {
  const [uiLang, setUiLang] = useState<UiLang>("fr");

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }
  }, []);

  const t = UI_TEXT[uiLang];

  function handleLangChange(nextLang: UiLang) {
    setUiLang(nextLang);
    localStorage.setItem("debat_ui_lang", nextLang);
  }

  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <div className="max-w-3xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">{t.guidePageTitle}</h1>
            <p className="text-sm text-slate-400 mt-1">{t.guidePageSubtitle}</p>
          </div>
          <div className="flex items-center gap-3">
            <select
              aria-label={t.uiLangLabel}
              value={uiLang}
              onChange={(e) => handleLangChange(e.target.value as UiLang)}
              className="rounded-lg bg-slate-900 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
            >
              <option value="fr">Français</option>
              <option value="en">English</option>
              <option value="es">Español</option>
            </select>
            <Link
              href="/"
              className="rounded-lg border border-slate-700 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-900 transition"
            >
              {t.backToArena}
            </Link>
          </div>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-4">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-lg font-semibold text-indigo-300">
              {t.guideGeminiTitle}
            </h2>
            <span className="text-xs px-2.5 py-1 rounded-full bg-indigo-950 text-indigo-300 border border-indigo-800/60">
              Google AI Studio
            </span>
          </div>
          <ol className="list-decimal list-inside space-y-2.5 text-sm text-slate-300 leading-relaxed">
            <li>
              {t.guideGeminiStep1Prefix}{" "}
              <a
                href="https://aistudio.google.com/"
                target="_blank"
                rel="noopener noreferrer"
                className="text-indigo-400 underline hover:text-indigo-300"
              >
                aistudio.google.com
              </a>{" "}
              {t.guideGeminiStep1Suffix}
            </li>
            <li>{t.guideGeminiStep2}</li>
            <li>
              {t.guideGeminiStep3Prefix}{" "}
              <code className="text-amber-300">AIza...</code>
              {t.guideGeminiStep3Suffix}
            </li>
            <li>{t.guideGeminiStep4}</li>
          </ol>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-4">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-lg font-semibold text-emerald-300">
              {t.guideOpenRouterTitle}
            </h2>
            <span className="text-xs px-2.5 py-1 rounded-full bg-emerald-950 text-emerald-300 border border-emerald-800/60">
              {t.guideOpenRouterBadge}
            </span>
          </div>
          <ol className="list-decimal list-inside space-y-2.5 text-sm text-slate-300 leading-relaxed">
            <li>
              {t.guideOpenRouterStep1Prefix}{" "}
              <a
                href="https://openrouter.ai/"
                target="_blank"
                rel="noopener noreferrer"
                className="text-emerald-400 underline hover:text-emerald-300"
              >
                openrouter.ai
              </a>{" "}
              {t.guideOpenRouterStep1Suffix}
            </li>
            <li>{t.guideOpenRouterStep2}</li>
            <li>
              {t.guideOpenRouterStep3Prefix}{" "}
              <code className="text-slate-200">ai-arena</code>
              {t.guideOpenRouterStep3Suffix}
            </li>
            <li>{t.guideOpenRouterStep4}</li>
          </ol>
        </section>

        <div className="rounded-xl border border-amber-900/50 bg-amber-950/20 p-5 text-xs text-amber-200/90 space-y-1.5">
          <p className="font-semibold text-amber-300">{t.guideTipTitle}</p>
          <p>{t.guideTipBody}</p>
        </div>
      </div>
      <PageFooter pageKey="guide-cles" lang={uiLang} />
    </main>
  );
}
