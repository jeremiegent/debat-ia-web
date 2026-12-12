"use client";

import React, { useEffect, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { PAGE_LAST_UPDATED_DE, type PageTimestampKey } from "@/lib/page-timestamps";

export function PageFooter({
  pageKey,
  lang = "fr",
}: {
  pageKey: PageTimestampKey;
  lang?: string;
}) {
  const [label, setLabel] = useState<string>(
    lang === "en" ? "Last updated (Germany time):" : "DerniÃ¨re modification de cette page :"
  );

  useEffect(() => {
    let active = true;
    const supabase = createClient();
    const effectiveLang = lang === "en" ? "en" : "fr";

    setLabel(
      effectiveLang === "en"
        ? "Last updated (Germany time):"
        : "DerniÃ¨re modification de cette page :"
    );

    supabase
      .from("ui_translations")
      .select("translation_value")
      .eq("lang", effectiveLang)
      .eq("translation_key", "footer.last_updated")
      .maybeSingle()
      .then(({ data, error }) => {
        if (!active || error) return;
        if (data && typeof data.translation_value === "string" && data.translation_value.trim()) {
          setLabel(data.translation_value);
        }
      });

    return () => {
      active = false;
    };
  }, [lang]);

  const stamp = PAGE_LAST_UPDATED_DE[pageKey];
  if (!stamp) return null;

  return (
    <footer className="mt-10 border-t border-slate-800/70 pt-4 pb-6 text-center text-[11px] text-slate-500">
      <span>{label} </span>
      <span className="font-mono text-slate-400">{stamp}</span>
    </footer>
  );
}
