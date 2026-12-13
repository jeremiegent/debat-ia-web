"use client";

import { useEffect, useState } from "react";
import { createClient } from "@/lib/supabase/client";

export interface LangOption {
  code: string;
  label: string;
}

interface AllTranslationsSnapshot {
  byLang: Record<string, Record<string, string>>;
  langs: LangOption[];
}

let snapshotCache: AllTranslationsSnapshot | null = null;

function normalizeLangCode(raw: unknown): string {
  if (typeof raw !== "string") return "";
  return raw.toLowerCase().replace(/[^a-z0-9_-]/g, "").trim();
}

function buildSnapshot(rows: Array<{ lang?: unknown; translation_key?: unknown; translation_value?: unknown }>): AllTranslationsSnapshot {
  const byLang: Record<string, Record<string, string>> = {};
  const seenCodes = new Set<string>();

  for (const row of rows) {
    if (!row) continue;
    const code = normalizeLangCode(row.lang);
    const key = typeof row.translation_key === "string" ? row.translation_key.trim() : "";
    const val = typeof row.translation_value === "string" ? row.translation_value : "";
    if (!code || !key) continue;
    seenCodes.add(code);
    if (!byLang[code]) byLang[code] = {};
    if (val.trim().length > 0) {
      byLang[code][key] = val;
    }
  }

  const uniqueLangMap = new Map<string, LangOption>();
  for (const code of seenCodes) {
    if (uniqueLangMap.has(code)) continue;
    const customLabel =
      byLang[code]?.[`lang.label.${code}`] ||
      byLang["fr"]?.[`lang.label.${code}`] ||
      byLang["en"]?.[`lang.label.${code}`];
    const label =
      typeof customLabel === "string" && customLabel.trim().length > 0
        ? customLabel.trim()
        : code.toUpperCase();
    uniqueLangMap.set(code, { code, label });
  }

  return { byLang, langs: Array.from(uniqueLangMap.values()) };
}

export function useDbTranslations(lang?: string | null) {
  const [snapshot, setSnapshot] = useState<AllTranslationsSnapshot | null>(() => snapshotCache);
  const [loaded, setLoaded] = useState<boolean>(() => Boolean(snapshotCache));

  useEffect(() => {
    let active = true;
    const supabase = createClient();
    supabase
      .from("ui_translations")
      .select("lang, translation_key, translation_value")
      .then(({ data, error }) => {
        if (!active || error || !Array.isArray(data)) return;
        const built = buildSnapshot(data);
        snapshotCache = built;
        setSnapshot(built);
        setLoaded(true);
      });
    return () => {
      active = false;
    };
  }, []);

  const availableLangs: LangOption[] = snapshot?.langs ?? [];
  const normalizedInput = normalizeLangCode(lang);
  const activeLang =
    normalizedInput.length > 0
      ? normalizedInput
      : availableLangs[0]?.code ?? "";
  const map: Record<string, string> = (activeLang && snapshot?.byLang[activeLang]) ? snapshot.byLang[activeLang] : {};

  function tr(key: string): string {
    const val = map[key];
    return typeof val === "string" ? val : "";
  }

  const uniqueAvailableLangs = Array.from(
    new Map(availableLangs.map((item) => [normalizeLangCode(item.code), item])).values()
  ).filter((item) => item.code.length > 0);
  return { lang: activeLang, availableLangs: uniqueAvailableLangs, translations: map, tr, loaded };
}
