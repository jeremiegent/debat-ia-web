$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

Add-Type -AssemblyName System.IO.Compression.FileSystem

# 1. Localiser le zip source le plus recent
$searchDirs = @(
  (Join-Path $env:USERPROFILE "Downloads"),
  "C:\debat-ia-web-export"
)
$zipItem = $null
foreach ($dir in $searchDirs) {
  if (Test-Path $dir) {
    $cand = Get-ChildItem -Path $dir -Filter "debat-ia-web-source_*.zip" -ErrorAction SilentlyContinue |
      Sort-Object LastWriteTime -Descending |
      Select-Object -First 1
    if ($cand) {
      if (-not $zipItem -or $cand.LastWriteTime -gt $zipItem.LastWriteTime) {
        $zipItem = $cand
      }
    }
  }
}

if (-not $zipItem) {
  Write-Error "Archive debat-ia-web-source_*.zip introuvable dans Downloads ou C:\debat-ia-web-export."
}

Write-Host "Archive utilisee : $($zipItem.FullName)" -ForegroundColor Cyan

$pages = @{
  "home"          = @{ zipEntry = "src/app/page.tsx"; target = (Join-Path $projectRoot "src\app\page.tsx"); langVar = "uiLang" }
  "hall-of-fame"  = @{ zipEntry = "src/app/hall-of-fame/page.tsx"; target = (Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"); langVar = "lang" }
  "profil"        = @{ zipEntry = "src/app/profil/page.tsx"; target = (Join-Path $projectRoot "src\app\profil\page.tsx"); langVar = "uiLang" }
  "documentation" = @{ zipEntry = "src/app/documentation/page.tsx"; target = (Join-Path $projectRoot "src\app\documentation\page.tsx"); langVar = "uiLang" }
  "guide-cles"    = @{ zipEntry = "src/app/guide-cles/page.tsx"; target = (Join-Path $projectRoot "src\app\guide-cles\page.tsx"); langVar = "uiLang" }
  "reset-pw"      = @{ zipEntry = "src/app/reinitialiser-mot-de-passe/page.tsx"; target = (Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"); langVar = "uiLang" }
}

$zipArchive = [System.IO.Compression.ZipFile]::OpenRead($zipItem.FullName)
try {
  foreach ($kv in $pages.GetEnumerator()) {
    $entryName = $kv.Value.zipEntry
    $targetPath = $kv.Value.target
    $entry = $zipArchive.GetEntry($entryName)
    if (-not $entry) {
      # Essayer avec antislash au cas ou
      $entry = $zipArchive.GetEntry(($entryName -replace "/", "\"))
    }
    if (-not $entry) {
      Write-Warning "Entree $entryName absente du zip."
      continue
    }

    $reader = New-Object System.IO.StreamReader($entry.Open(), [System.Text.Encoding]::UTF8)
    try {
      $cleanText = ($reader.ReadToEnd()) -replace "`r`n", "`n"
    } finally {
      $reader.Close()
    }

    $targetDir = Split-Path -Parent $targetPath
    if (-not (Test-Path $targetDir)) {
      New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($targetPath, $cleanText, $utf8NoBom)
  }
} finally {
  $zipArchive.Dispose()
}
Write-Host "OK - Fichiers de pages restaures depuis l'archive." -ForegroundColor Green

# 2. Ecrire PageFooter.tsx (libelle depuis public.ui_translations + heure allemande)
$footerPath = Join-Path $projectRoot "src\components\PageFooter.tsx"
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

# 3. Appliquer les modifications propres ligne par ligne sur chaque page
foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  $langVar = $kv.Value.langVar
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $outLines = New-Object System.Collections.Generic.List[string]
  $importAdded = $false
  $footerTag = ('<PageFooter pageKey="{0}" lang={{{1}}} />' -f $pKey, $langVar)

  foreach ($ln in $lines) {
    $tr = $ln.Trim()

    # Retirer les options en dur de/es si presentes
    if ($tr -eq '<option value="de">Deutsch</option>' -or $tr -eq '<option value="es">Español</option>') {
      continue
    }

    # Corriger saving ? en utilisant uiLang dans profil
    $curLine = $ln
    if ($pKey -eq "profil" -and $curLine.Contains('{saving ? "Enregistrement en cours..." : t.saveProfileBtn}')) {
      $curLine = $curLine.Replace(
        '{saving ? "Enregistrement en cours..." : t.saveProfileBtn}',
        '{saving ? (uiLang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}'
      )
    }

    # Inserer PageFooter juste avant chaque ligne fermante </main>
    if ($tr -eq "</main>") {
      $indent = ""
      if ($curLine -match '^([ \t]*)</main>') {
        $indent = $matches[1]
      }
      $outLines.Add($indent + "  " + $footerTag)
    }

    $outLines.Add($curLine)

    if (-not $importAdded -and $tr.StartsWith("import ") -and $tr.Contains('from "@/lib/i18n"')) {
      $outLines.Add('import { PageFooter } from "@/components/PageFooter";')
      $importAdded = $true
    }
  }

  if (-not $importAdded) {
    $outLines.Insert(2, 'import { PageFooter } from "@/components/PageFooter";')
  }

  [System.IO.File]::WriteAllText($pPath, (($outLines.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey mis a jour." -ForegroundColor Green
}

# 4. Ecrire les horodatages finaux en heure allemande (Europe/Berlin)
$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")
$tsLines = @(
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
foreach ($kv in $pages.GetEnumerator()) {
  $p = $kv.Value.target
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $utcDt = $lw.ToUniversalTime()
    $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
    $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
    $formatted = ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
    $tsLines += ('  "{0}": "{1}",' -f $kv.Key, $formatted)
  } else {
    $tsLines += ('  "{0}": "",' -f $kv.Key)
  }
}
$tsLines += "};"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - Horodatages en heure allemande ecrits dans $tsLibPath." -ForegroundColor Green