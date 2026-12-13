"use client";

import { useDbTranslations } from "@/lib/i18n-db";


import { ArenaBackdrop } from "@/components/ArenaBackdrop";
import { ArenaHeader } from "@/components/ArenaHeader";
import { PageFooter } from "@/components/PageFooter";




import { useEffect, useState } from "react";
import Link from "next/link";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

export default function DocumentationPage() {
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
        <section className="relative rounded-xl border border-slate-700/80 bg-slate-950 p-6 space-y-2.5 z-10">
          <h2 className="text-lg font-semibold text-indigo-300">
            {t.docPurposeTitle}
          </h2>
          <p className="text-sm text-slate-100 leading-relaxed">
            {t.docPurposeBody}
          </p>
        </section>

        <section className="relative rounded-xl border border-slate-700/80 bg-slate-950 p-6 space-y-3 z-10">
          <h2 className="text-lg font-semibold text-emerald-300">
            {t.docModesTitle}
          </h2>
          <p className="text-sm text-slate-100 leading-relaxed">
            {t.docModesDebate}
          </p>
          <p className="text-sm text-slate-100 leading-relaxed">
            {t.docModesDialogue}
          </p>
        </section>

        <section className="relative rounded-xl border border-slate-700/80 bg-slate-950 p-6 space-y-2.5 z-10">
          <h2 className="text-lg font-semibold text-amber-300">
            {t.docControlsTitle}
          </h2>
          <p className="text-sm text-slate-100 leading-relaxed">
            {t.docControlsBody}
          </p>
        </section>

        <section className="relative rounded-xl border border-slate-700/80 bg-slate-950 p-6 space-y-2.5 z-10">
          <h2 className="text-lg font-semibold text-sky-300">
            {t.docSecurityTitle}
          </h2>
          <p className="text-sm text-slate-100 leading-relaxed">
            {t.docSecurityBody}
          </p>
        </section>
      </div>
      <PageFooter pageKey="documentation" lang={uiLang} />
    </main>
  );
}












