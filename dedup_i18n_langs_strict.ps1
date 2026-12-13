$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$pages = @{
  "home"          = Join-Path $projectRoot "src\app\page.tsx"
  "hall-of-fame"  = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
  "profil"        = Join-Path $projectRoot "src\app\profil\page.tsx"
  "documentation" = Join-Path $projectRoot "src\app\documentation\page.tsx"
  "guide-cles"    = Join-Path $projectRoot "src\app\guide-cles\page.tsx"
  "reset-pw"      = Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"
}

$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")

function Format-BerlinDateTime([datetime]$dt) {
  $utcDt = $dt.ToUniversalTime()
  $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
  $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
  return ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
}

function Write-TimestampsFile([string]$outPath) {
  $lines = @(
    "// Auto-generated page last-modified timestamps in German time (Europe/Berlin).",
    "export type PageTimestampKey =",
    '  | "home"',
    '  | "hall-of-fame"',
    '  | "profil"',
    '  | "documentation"',
    '  | "guide-cles"',
    '  | "reset-pw";',
    "",
    "export const PAGE_LAST_UPDATED_DE: Record<PageTimestampKey, string> = {"
  )
  foreach ($key in $pages.Keys) {
    $p = $pages[$key]
    if (Test-Path $p) {
      $lw = (Get-Item $p).LastWriteTime
      $formatted = Format-BerlinDateTime $lw
      $lines += ('  "{0}": "{1}",' -f $key, $formatted)
    } else {
      $lines += ('  "{0}": "",' -f $key)
    }
  }
  $lines += "};"
  [System.IO.File]::WriteAllText($outPath, ($lines -join "`n") + "`n", $utf8NoBom)
}

$i18nPath = Join-Path $projectRoot "src\lib\i18n-db.ts"
$i18nLines = @(
  '"use client";',
  '',
  'import { useEffect, useState } from "react";',
  'import { createClient } from "@/lib/supabase/client";',
  '',
  'export interface LangOption {',
  '  code: string;',
  '  label: string;',
  '}',
  '',
  'interface AllTranslationsSnapshot {',
  '  byLang: Record<string, Record<string, string>>;',
  '  langs: LangOption[];',
  '}',
  '',
  'let snapshotCache: AllTranslationsSnapshot | null = null;',
  '',
  'function normalizeLangCode(raw: unknown): string {',
  '  if (typeof raw !== "string") return "";',
  '  return raw.toLowerCase().replace(/[^a-z0-9_-]/g, "").trim();',
  '}',
  '',
  'function buildSnapshot(rows: Array<{ lang?: unknown; translation_key?: unknown; translation_value?: unknown }>): AllTranslationsSnapshot {',
  '  const byLang: Record<string, Record<string, string>> = {};',
  '  const seenCodes = new Set<string>();',
  '',
  '  for (const row of rows) {',
  '    if (!row) continue;',
  '    const code = normalizeLangCode(row.lang);',
  '    const key = typeof row.translation_key === "string" ? row.translation_key.trim() : "";',
  '    const val = typeof row.translation_value === "string" ? row.translation_value : "";',
  '    if (!code || !key) continue;',
  '    seenCodes.add(code);',
  '    if (!byLang[code]) byLang[code] = {};',
  '    if (val.trim().length > 0) {',
  '      byLang[code][key] = val;',
  '    }',
  '  }',
  '',
  '  const uniqueLangMap = new Map<string, LangOption>();',
  '  for (const code of seenCodes) {',
  '    if (uniqueLangMap.has(code)) continue;',
  '    const customLabel =',
  '      byLang[code]?.[`lang.label.${code}`] ||',
  '      byLang["fr"]?.[`lang.label.${code}`] ||',
  '      byLang["en"]?.[`lang.label.${code}`];',
  '    const label =',
  '      typeof customLabel === "string" && customLabel.trim().length > 0',
  '        ? customLabel.trim()',
  '        : code.toUpperCase();',
  '    uniqueLangMap.set(code, { code, label });',
  '  }',
  '',
  '  return { byLang, langs: Array.from(uniqueLangMap.values()) };',
  '}',
  '',
  'export function useDbTranslations(lang?: string | null) {',
  '  const [snapshot, setSnapshot] = useState<AllTranslationsSnapshot | null>(() => snapshotCache);',
  '  const [loaded, setLoaded] = useState<boolean>(() => Boolean(snapshotCache));',
  '',
  '  useEffect(() => {',
  '    let active = true;',
  '    const supabase = createClient();',
  '    supabase',
  '      .from("ui_translations")',
  '      .select("lang, translation_key, translation_value")',
  '      .then(({ data, error }) => {',
  '        if (!active || error || !Array.isArray(data)) return;',
  '        const built = buildSnapshot(data);',
  '        snapshotCache = built;',
  '        setSnapshot(built);',
  '        setLoaded(true);',
  '      });',
  '    return () => {',
  '      active = false;',
  '    };',
  '  }, []);',
  '',
  '  const availableLangs: LangOption[] = snapshot?.langs ?? [];',
  '  const normalizedInput = normalizeLangCode(lang);',
  '  const activeLang =',
  '    normalizedInput.length > 0',
  '      ? normalizedInput',
  '      : availableLangs[0]?.code ?? "";',
  '  const map: Record<string, string> = (activeLang && snapshot?.byLang[activeLang]) ? snapshot.byLang[activeLang] : {};',
  '',
  '  function tr(key: string): string {',
  '    const val = map[key];',
  '    return typeof val === "string" ? val : "";',
  '  }',
  '',
  '  return { lang: activeLang, availableLangs, translations: map, tr, loaded };',
  '}'
)
[System.IO.File]::WriteAllText($i18nPath, ($i18nLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - i18n-db.ts deduplicite." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green