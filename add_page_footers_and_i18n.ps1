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
  $lines = @()
  $lines += "// Auto-generated page last-modified timestamps in German time (Europe/Berlin)."
  $lines += "export type PageTimestampKey ="
  $lines += '  | "home"'
  $lines += '  | "hall-of-fame"'
  $lines += '  | "profil"'
  $lines += '  | "documentation"'
  $lines += '  | "guide-cles"'
  $lines += '  | "reset-pw";'
  $lines += ""
  $lines += "export const PAGE_LAST_UPDATED_DE: Record<PageTimestampKey, string> = {"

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

# 1. Generer src/lib/page-timestamps.ts
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
$tsLibDir = Split-Path -Parent $tsLibPath
if (-not (Test-Path $tsLibDir)) {
  New-Item -ItemType Directory -Path $tsLibDir -Force | Out-Null
}
Write-TimestampsFile $tsLibPath
Write-Host "OK - $tsLibPath genere." -ForegroundColor Green

# 2. Generer src/components/PageFooter.tsx connecte a public.ui_translations
$footerPath = Join-Path $projectRoot "src\components\PageFooter.tsx"
$footerDir = Split-Path -Parent $footerPath
if (-not (Test-Path $footerDir)) {
  New-Item -ItemType Directory -Path $footerDir -Force | Out-Null
}

$footerLines = @(
  '"use client";',
  "",
  'import React, { useEffect, useState } from "react";',
  'import { createClient } from "@/lib/supabase/client";',
  'import { PAGE_LAST_UPDATED_DE, type PageTimestampKey } from "@/lib/page-timestamps";',
  "",
  "export function PageFooter({",
  "  pageKey,",
  '  lang = "fr",',
  "}: {",
  "  pageKey: PageTimestampKey;",
  "  lang?: string;",
  "}) {",
  "  const [label, setLabel] = useState<string>(",
  '    lang === "en" ? "Last updated (Germany time):" : "Derniere modification de cette page :"',
  "  );",
  "",
  "  useEffect(() => {",
  "    let active = true;",
  "    const supabase = createClient();",
  '    const effectiveLang = lang === "en" ? "en" : "fr";',
  "",
  "    setLabel(",
  '      effectiveLang === "en"',
  '        ? "Last updated (Germany time):"',
  '        : "Derniere modification de cette page :"',
  "    );",
  "",
  "    supabase",
  '      .from("ui_translations")',
  '      .select("translation_value")',
  '      .eq("lang", effectiveLang)',
  '      .eq("translation_key", "footer.last_updated")',
  "      .maybeSingle()",
  "      .then(({ data, error }) => {",
  "        if (!active || error) return;",
  '        if (data && typeof data.translation_value === "string" && data.translation_value.trim()) {',
  "          setLabel(data.translation_value);",
  "        }",
  "      });",
  "",
  "    return () => {",
  "      active = false;",
  "    };",
  "  }, [lang]);",
  "",
  "  const stamp = PAGE_LAST_UPDATED_DE[pageKey];",
  "  if (!stamp) return null;",
  "",
  "  return (",
  '    <footer className="mt-10 border-t border-slate-800/70 pt-4 pb-6 text-center text-[11px] text-slate-500">',
  "      <span>{label} </span>",
  '      <span className="font-mono text-slate-400">{stamp}</span>',
  "    </footer>",
  "  );",
  "}"
)

[System.IO.File]::WriteAllText($footerPath, ($footerLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - $footerPath genere." -ForegroundColor Green

# 3. Nettoyer l'ancienne mention figee dans hall-of-fame et ajouter <PageFooter /> sur chaque page
foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $raw = [System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8)

  if ($pKey -eq "hall-of-fame") {
    $raw = [regex]::Replace($raw, '(?m)^export const HOF_PAGE_UPDATED\s*=.*$\r?\n?', "")
    $raw = [regex]::Replace($raw, "Mise[^\r\n]*2026-12-12[^\r\n]*CET[^\r\n]*", "")
  }

  if ($raw -notmatch "import \{ PageFooter \}") {
    $importSnippet = 'import { PageFooter } from "@/components/PageFooter";'
    if ($raw -match '(?m)^"use client";\s*\r?\n') {
      $raw = [regex]::Replace($raw, '(?m)^("use client";\s*\r?\n)', ('$1' + "`n" + $importSnippet + "`n"), 1)
    } else {
      $raw = $importSnippet + "`n" + $raw
    }
  }

  $langProp = if ($pKey -eq "hall-of-fame") { "lang={lang}" } else { "lang={uiLang}" }
  $footerTag = ('<PageFooter pageKey="{0}" {1} />' -f $pKey, $langProp)

  if ($raw -notmatch "<PageFooter\b") {
    $lastMainClose = $raw.LastIndexOf("</main>")
    if ($lastMainClose -ge 0) {
      $raw = $raw.Substring(0, $lastMainClose) + "`n      " + $footerTag + "`n    " + $raw.Substring($lastMainClose)
    }
  }

  [System.IO.File]::WriteAllText($pPath, $raw, $utf8NoBom)
  Write-Host "OK - Footer ajoute sur $pKey ($pPath)" -ForegroundColor Green
}

# 4. Mettre a jour les horodatages finaux apres modification des fichiers de pages
Write-TimestampsFile $tsLibPath
Write-Host "OK - Horodatages finaux mis a jour dans $tsLibPath" -ForegroundColor Green