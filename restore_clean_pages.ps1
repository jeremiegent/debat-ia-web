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

# 1. PageFooter.tsx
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
  '    lang === "en" ? "Last updated (Germany time):" : "Dernière modification de cette page :"',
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
  '        : "Dernière modification de cette page :"',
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

# 2. En-tetes propres par page
$pageHeaders = @{
  "documentation" = @(
    '"use client";',
    "",
    'import { useEffect, useState } from "react";',
    'import Link from "next/link";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { PageFooter } from "@/components/PageFooter";',
    ""
  )
  "guide-cles" = @(
    '"use client";',
    "",
    'import { useEffect, useState } from "react";',
    'import Link from "next/link";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { PageFooter } from "@/components/PageFooter";',
    ""
  )
  "hall-of-fame" = @(
    '"use client";',
    "",
    'import React, { useCallback, useEffect, useMemo, useState } from "react";',
    'import Link from "next/link";',
    'import { createClient } from "@/lib/supabase/client";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { PageFooter } from "@/components/PageFooter";',
    ""
  )
  "home" = @(
    '"use client";',
    "",
    'import { FormattedLlmResponse } from "@/components/FormattedLlmResponse";',
    'import { useCallback, useEffect, useState } from "react";',
    'import Link from "next/link";',
    'import { createClient } from "@/lib/supabase/client";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { computeArenaPoints } from "@/lib/scoring";',
    'import {',
    '  KNOWLEDGE_TAXONOMY,',
    '  getDomainLabel,',
    '  getSubdomainLabel,',
    '  normalizeDomainId,',
    '  normalizeSubdomainId,',
    '} from "@/lib/taxonomy";',
    'import { ArenaBackdrop } from "@/components/ArenaBackdrop";',
    'import type { User } from "@supabase/supabase-js";',
    'import { PageFooter } from "@/components/PageFooter";',
    ""
  )
  "profil" = @(
    '"use client";',
    "",
    'import { useEffect, useState } from "react";',
    'import Link from "next/link";',
    'import { createClient } from "@/lib/supabase/client";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { ArenaBackdrop } from "@/components/ArenaBackdrop";',
    'import { PageFooter } from "@/components/PageFooter";',
    ""
  )
  "reset-pw" = @(
    '"use client";',
    "",
    'import { useEffect, useState } from "react";',
    'import Link from "next/link";',
    'import { createClient } from "@/lib/supabase/client";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { PageFooter } from "@/components/PageFooter";',
    ""
  )
}

foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $raw = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $lines = $raw -split "`n"

  # Trouver le debut de la declaration export default function ...
  $funcIdx = -1
  for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i].TrimStart().StartsWith("export default function ")) {
      $funcIdx = $i
      break
    }
  }
  if ($funcIdx -lt 0) {
    Write-Warning "Declaration export default function introuvable dans $pPath"
    continue
  }

  $restLines = $lines[$funcIdx..($lines.Length - 1)]
  $cleanedBody = New-Object System.Collections.Generic.List[string]

  foreach ($ln in $restLines) {
    $tr = $ln.Trim()
    if ($tr.StartsWith("<PageFooter ")) { continue }
    if ($tr -ne "</main>" -and $ln.Contains("</main>")) { continue }
    if ($tr -eq '<option value="de">Deutsch</option>') { continue }
    if ($tr -eq '<option value="es">Español</option>') { continue }

    $lineOut = $ln
    if ($pKey -eq "profil" -and $lineOut.Contains('saving ? (lang === "en"')) {
      $lineOut = $lineOut.Replace('saving ? (lang === "en"', 'saving ? (uiLang === "en"')
    }
    $cleanedBody.Add($lineOut)
  }

  $langProp = if ($pKey -eq "hall-of-fame") { "lang={lang}" } else { "lang={uiLang}" }
  $footerTag = ('<PageFooter pageKey="{0}" {1} />' -f $pKey, $langProp)

  $finalLines = New-Object System.Collections.Generic.List[string]
  foreach ($h in $pageHeaders[$pKey]) {
    $finalLines.Add($h)
  }

  foreach ($ln in $cleanedBody) {
    if ($ln.Trim() -eq "</main>") {
      $indent = ""
      if ($ln -match '^([ \t]*)</main>') {
        $indent = $matches[1]
      }
      $finalLines.Add($indent + "  " + $footerTag)
    }
    $finalLines.Add($ln)
  }

  [System.IO.File]::WriteAllText($pPath, (($finalLines.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey restaure proprement." -ForegroundColor Green
}

# 3. Horodatages finaux en heure allemande
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - Horodatages mis a jour dans $tsLibPath." -ForegroundColor Green