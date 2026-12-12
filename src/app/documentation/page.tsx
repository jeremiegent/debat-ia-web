"use client";

import { PageFooter } from "@/components/PageFooter";

import { useEffect, useState } from "react";
import Link from "next/link";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

export default function DocumentationPage() {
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
            <h1 className="text-2xl font-semibold">{t.docPageTitle}</h1>
            <p className="text-sm text-slate-400 mt-1">{t.docPageSubtitle}</p>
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

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-2.5">
          <h2 className="text-lg font-semibold text-indigo-300">
            {t.docPurposeTitle}
          </h2>
          <p className="text-sm text-slate-300 leading-relaxed">
            {t.docPurposeBody}
          </p>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-3">
          <h2 className="text-lg font-semibold text-emerald-300">
            {t.docModesTitle}
          </h2>
          <p className="text-sm text-slate-300 leading-relaxed">
            {t.docModesDebate}
          </p>
          <p className="text-sm text-slate-300 leading-relaxed">
            {t.docModesDialogue}
          </p>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-2.5">
          <h2 className="text-lg font-semibold text-amber-300">
            {t.docControlsTitle}
          </h2>
          <p className="text-sm text-slate-300 leading-relaxed">
            {t.docControlsBody}
          </p>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-2.5">
          <h2 className="text-lg font-semibold text-sky-300">
            {t.docSecurityTitle}
          </h2>
          <p className="text-sm text-slate-300 leading-relaxed">
            {t.docSecurityBody}
          </p>
        </section>
      </div>
      <PageFooter pageKey="documentation" lang={uiLang} />
    </main>
  );
}
