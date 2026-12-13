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

function Convert-ToSlugKey([string]$prefix, [string]$rawText) {
  $clean = $rawText.Trim()
  if ($clean.Length -gt 48) { $clean = $clean.Substring(0, 48) }
  $ascii = [System.Text.Encoding]::ASCII.GetString(
    [System.Text.Encoding]::Convert(
      [System.Text.Encoding]::UTF8,
      [System.Text.Encoding]::GetEncoding([System.Text.Encoding]::ASCII.EncodingName, (New-Object System.Text.EncoderReplacementFallback("")), (New-Object System.Text.DecoderExceptionFallback)),
      [System.Text.Encoding]::UTF8.GetBytes($clean)
    )
  )
  $slug = [regex]::Replace($ascii.ToLowerInvariant(), '[^a-z0-9]+', '_').Trim('_')
  if ([string]::IsNullOrWhiteSpace($slug)) { $slug = "label" }
  return ($prefix + "." + $slug)
}

function Escape-SqlLiteral([string]$s) {
  return "'" + ($s -replace "'", "''") + "'"
}

# 1. Creer src/lib/i18n-db.ts pour charger dynamiquement public.ui_translations
$i18nPath = Join-Path $projectRoot "src\lib\i18n-db.ts"
$i18nDir = Split-Path -Parent $i18nPath
if (-not (Test-Path $i18nDir)) { New-Item -ItemType Directory -Path $i18nDir -Force | Out-Null }

$i18nLines = @(
  '"use client";',
  '',
  'import { useEffect, useState } from "react";',
  'import { createClient } from "@/lib/supabase/client";',
  '',
  'export type UiLangCode = "fr" | "en";',
  '',
  'const translationCache: Record<string, Record<string, string>> = {};',
  '',
  'export function normalizeUiLang(raw?: string | null): UiLangCode {',
  '  return raw === "en" ? "en" : "fr";',
  '}',
  '',
  'export function useDbTranslations(lang?: string | null) {',
  '  const effectiveLang = normalizeUiLang(lang);',
  '  const [map, setMap] = useState<Record<string, string>>(() => translationCache[effectiveLang] ?? {});',
  '  const [loaded, setLoaded] = useState<boolean>(() => Boolean(translationCache[effectiveLang]));',
  '',
  '  useEffect(() => {',
  '    let active = true;',
  '    if (translationCache[effectiveLang]) {',
  '      setMap(translationCache[effectiveLang]);',
  '      setLoaded(true);',
  '    }',
  '    const supabase = createClient();',
  '    supabase',
  '      .from("ui_translations")',
  '      .select("translation_key, translation_value")',
  '      .eq("lang", effectiveLang)',
  '      .then(({ data, error }) => {',
  '        if (!active || error || !Array.isArray(data)) return;',
  '        const nextMap: Record<string, string> = {};',
  '        for (const row of data) {',
  '          if (row && typeof row.translation_key === "string" && typeof row.translation_value === "string") {',
  '            if (row.translation_value.trim().length > 0) {',
  '              nextMap[row.translation_key] = row.translation_value;',
  '            }',
  '          }',
  '        }',
  '        translationCache[effectiveLang] = nextMap;',
  '        setMap(nextMap);',
  '        setLoaded(true);',
  '      });',
  '    return () => {',
  '      active = false;',
  '    };',
  '  }, [effectiveLang]);',
  '',
  '  function tr(key: string, fallback = ""): string {',
  '    const val = map[key];',
  '    if (typeof val === "string" && val.trim().length > 0) {',
  '      return val;',
  '    }',
  '    return fallback;',
  '  }',
  '',
  '  return { lang: effectiveLang, translations: map, tr, loaded };',
  '}'
)
[System.IO.File]::WriteAllText($i18nPath, ($i18nLines -join "`n") + "`n", $utf8NoBom)

# 2. Transformer les textes JSX en dur des pages vers trDb(key, fallback) et collecter les cles SQL
$sqlEntries = New-Object System.Collections.Generic.List[string]
$seenSqlKeys = @{}
$hasLetterPattern = '[A-Za-z\u00C0-\u024F]'

foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $langVar = if ($pKey -eq "hall-of-fame") { "lang" } else { "uiLang" }
  $hookCall = ('  const { tr: trDb } = useDbTranslations(__LANG__);' -replace '__LANG__', $langVar)

  $cleaned = New-Object System.Collections.Generic.List[string]
  foreach ($ln in $lines) {
    $t = $ln.Trim()
    if ($t -eq 'import { useDbTranslations } from "@/lib/i18n-db";') { continue }
    if ($t.StartsWith("const { tr: trDb } = useDbTranslations(")) { continue }

    $cur = $ln
    $matches = [regex]::Matches($cur, '>([^<>{}\r\n]{2,140})<')
    for ($mIdx = $matches.Count - 1; $mIdx -ge 0; $mIdx--) {
      $m = $matches[$mIdx]
      $inner = $m.Groups[1].Value.Trim()
      if (($inner -match $hasLetterPattern) -and -not ($inner -match '^(?:https?://|/|v$|fr$|en$|0-9|\s*$)')) {
        $dbKey = Convert-ToSlugKey ($pKey -replace '-', '_') $inner
        $escapedFallback = ($inner -replace '\\', '\\\\') -replace '"', '\"'
        $replacement = ('>{trDb("__KEY__", "__FB__")}<' -replace '__KEY__', $dbKey) -replace '__FB__', $escapedFallback
        $cur = $cur.Remove($m.Index, $m.Length).Insert($m.Index, $replacement)

        $sqlKeyId = "fr|" + $dbKey
        if (-not $seenSqlKeys.ContainsKey($sqlKeyId)) {
          $seenSqlKeys[$sqlKeyId] = $true
          $sqlEntries.Add(('({0}, {1}, {2})' -f (Escape-SqlLiteral "fr"), (Escape-SqlLiteral $dbKey), (Escape-SqlLiteral $inner)))
        }
      }
    }

    $cleaned.Add($cur)
  }

  $withImport = New-Object System.Collections.Generic.List[string]
  $insertedImport = $false
  foreach ($ln in $cleaned) {
    $withImport.Add($ln)
    if (-not $insertedImport -and $ln.Trim() -eq '"use client";') {
      $withImport.Add("")
      $withImport.Add('import { useDbTranslations } from "@/lib/i18n-db";')
      $insertedImport = $true
    }
  }
  if (-not $insertedImport) {
    $withImport.Insert(0, 'import { useDbTranslations } from "@/lib/i18n-db";')
  }

  $withHook = New-Object System.Collections.Generic.List[string]
  $insertedHook = $false
  foreach ($ln in $withImport) {
    $withHook.Add($ln)
    if (-not $insertedHook -and ($ln -match 'export\s+(?:default\s+)?function\s+\w+\s*\(')) {
      $withHook.Add($hookCall)
      $insertedHook = $true
    }
  }

  [System.IO.File]::WriteAllText($pPath, (($withHook.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Traduction dynamique branchee sur $pKey." -ForegroundColor Green
}

# 3. Generer supabase/seed_ui_translations.sql
$sqlDir = Join-Path $projectRoot "supabase"
if (-not (Test-Path $sqlDir)) { New-Item -ItemType Directory -Path $sqlDir -Force | Out-Null }
$sqlPath = Join-Path $sqlDir "seed_ui_translations.sql"

$sqlHeader = @(
  "-- Seed translations for public.ui_translations.",
  "insert into public.ui_translations (lang, translation_key, translation_value)",
  "values"
)
$sqlFooter = @(
  "on conflict (lang, translation_key) do update",
  "set translation_value = excluded.translation_value;"
)

if ($sqlEntries.Count -gt 0) {
  $sqlBody = ($sqlEntries.ToArray()) -join ",`n"
  [System.IO.File]::WriteAllText($sqlPath, (($sqlHeader + @($sqlBody) + $sqlFooter) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Seed SQL ecrit dans $sqlPath ($($sqlEntries.Count) entrees)." -ForegroundColor Green
}

# 4. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green