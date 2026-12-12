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

# 1. S'assurer que PageFooter.tsx existe et est propre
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

# 2. Reparer et nettoyer chaque fichier de page
$oldOptionsBlock = @(
  '        <option value="fr">Français</option>',
  '        <option value="en">English</option>',
  '        <option value="de">Deutsch</option>',
  '        <option value="es">Español</option>'
) -join "`n"

$newOptionsBlock = @(
  '        {["fr", "en"].map((code) => (',
  '          <option key={code} value={code}>{code === "fr" ? "Français" : "English"}</option>',
  '        ))}'
) -join "`n"

foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $raw = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

  # Reparer si "use client"; a ete coupe par un PageFooter
  $raw = [regex]::Replace(
    $raw,
    '(?s)^"use cl[\r\n]+\s*<PageFooter[^>]*/>\s*</main>e</main>t";',
    '"use client";'
  )

  # Retirer les <PageFooter ... /> deja presents pour les reposer proprement
  $raw = [regex]::Replace($raw, '(?m)^\s*<PageFooter\b[^>]*/>\s*\r?\n?', '')

  if ($raw.Contains($oldOptionsBlock)) {
    $raw = $raw.Replace($oldOptionsBlock, $newOptionsBlock)
  }

  if (-not $raw.Contains('import { PageFooter } from "@/components/PageFooter";')) {
    $impLine = 'import { PageFooter } from "@/components/PageFooter";'
    if ($raw.StartsWith('"use client";')) {
      $raw = '"use client";' + "`n`n" + $impLine + $raw.Substring('"use client";'.Length)
    } else {
      $raw = $impLine + "`n" + $raw
    }
  }

  if ($pKey -eq "profil") {
    $raw = $raw.Replace(
      '{saving ? "Enregistrement en cours..." : t.saveProfileBtn}',
      '{saving ? (uiLang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}'
    )
    $raw = $raw.Replace(
      '{saving ? (lang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}',
      '{saving ? (uiLang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}'
    )
  }

  $langProp = if ($pKey -eq "hall-of-fame") { "lang={lang}" } else { "lang={uiLang}" }
  $footerTag = ('<PageFooter pageKey="{0}" {1} />' -f $pKey, $langProp)

  # Inserer uniquement avant les vraies balises fermantes </main> en fin de ligne
  $raw = [regex]::Replace(
    $raw,
    '(?m)^([ \t]*)</main>',
    ('$1  ' + $footerTag + "`n" + '$1</main>')
  )

  [System.IO.File]::WriteAllText($pPath, $raw, $utf8NoBom)
  Write-Host "OK - $pKey repare et mis a jour." -ForegroundColor Green
}

# 3. Mettre a jour src/lib/page-timestamps.ts
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - Horodatages mis a jour dans $tsLibPath." -ForegroundColor Green