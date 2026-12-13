"use client";

import { useDbTranslations } from "@/lib/i18n-db";

import { ArenaBackdrop } from "@/components/ArenaBackdrop";
import { ArenaHeader } from "@/components/ArenaHeader";
import { PageFooter } from "@/components/PageFooter";




import { useEffect, useState } from "react";
import Link from "next/link";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

export default function GuideClesPage() {
  const [uiLang, setUiLang] = useState<string>("fr");
  const { tr: trDb, availableLangs: dbLangs } = useDbTranslations(uiLang);

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as string | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }
  }, []);

  const t = (((UI_TEXT as Record<string, any>)[uiLang]) ?? (UI_TEXT as Record<string, any>)["fr"] ?? Object.values(UI_TEXT as Record<string, any>)[0]);

  function handleLangChange(nextLang: string) {
    setUiLang(nextLang);
    localStorage.setItem("debat_ui_lang", nextLang);
  }

  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <ArenaHeader lang={uiLang} onLangChange={(next) => { const v = next as string; setUiLang(v); if (typeof window !== "undefined") window.localStorage.setItem("debat_ui_lang", v); }} />
      <div className="relative max-w-3xl mx-auto space-y-8 z-10">
        <section className="relative rounded-xl border border-slate-700/80 bg-slate-950 p-6 space-y-4 z-10">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-lg font-semibold text-indigo-300">
              {t.guideGeminiTitle}
            </h2>
            <span className="text-xs px-2.5 py-1 rounded-full bg-indigo-950 text-indigo-300 border border-indigo-800/60">
              Google AI Studio
            </span>
          </div>
          <ol className="list-decimal list-inside space-y-2.5 text-sm text-slate-100 leading-relaxed">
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
              <code className="text-amber-300">{trDb("guide_cles.aiza")}</code>
              {t.guideGeminiStep3Suffix}
            </li>
            <li>{t.guideGeminiStep4}</li>
          </ol>
        </section>

        <section className="relative rounded-xl border border-slate-700/80 bg-slate-950 p-6 space-y-4 z-10">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-lg font-semibold text-emerald-300">
              {t.guideOpenRouterTitle}
            </h2>
            <span className="text-xs px-2.5 py-1 rounded-full bg-emerald-950 text-emerald-300 border border-emerald-800/60">
              {t.guideOpenRouterBadge}
            </span>
          </div>
          <ol className="list-decimal list-inside space-y-2.5 text-sm text-slate-100 leading-relaxed">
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
              <code className="text-slate-100">{trDb("guide_cles.ai_arena")}</code>
              {t.guideOpenRouterStep3Suffix}
            </li>
            <li>{t.guideOpenRouterStep4}</li>
          </ol>
        </section>

        <div className="relative rounded-xl border border-amber-900/50 bg-slate-950 p-5 text-xs text-amber-100 space-y-1.5 z-10">
          <p className="font-semibold text-amber-300">{t.guideTipTitle}</p>
          <p>{t.guideTipBody}</p>
        </div>
      </div>
      <PageFooter pageKey="guide-cles" lang={uiLang} />
    </main>
  );
}











