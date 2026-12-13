"use client";

import React from "react";
import { useDbTranslations } from "@/lib/i18n-db";
import { PAGE_LAST_UPDATED_DE, type PageTimestampKey } from "@/lib/page-timestamps";

export function PageFooter({
  pageKey,
  lang,
}: {
  pageKey: PageTimestampKey;
  lang?: string;
}) {
  const { tr } = useDbTranslations(lang);
  const stamp = PAGE_LAST_UPDATED_DE[pageKey];
  if (!stamp) return null;

  return (
    <footer className="relative z-10 mx-auto mt-10 w-full max-w-6xl border-t border-slate-800/70 pt-4 pb-6 text-center text-[11px] text-slate-400">
      <span>{tr("footer.last_updated")} </span>
      <span className="font-mono text-slate-300">{stamp}</span>
    </footer>
  );
}
