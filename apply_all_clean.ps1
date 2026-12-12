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

# 1. Ecrire FormattedLlmResponse.tsx ameliore
$fmtPath = Join-Path $projectRoot "src\components\FormattedLlmResponse.tsx"
$fmtDir = Split-Path -Parent $fmtPath
if (-not (Test-Path $fmtDir)) {
  New-Item -ItemType Directory -Path $fmtDir -Force | Out-Null
}

$fmtLines = @(
  '"use client";',
  "",
  'import React from "react";',
  "",
  'export type ResponseVariant = "default" | "framing" | "turn" | "followup" | "summary";',
  "",
  "function renderInlineFormatting(text: string, accentClass: string): React.ReactNode[] {",
  "  const parts: React.ReactNode[] = [];",
  '  const tokenRegex = /(\*\*[^*]+\*\*|\*[^*\s][^*]*\*|`[^`]+`)/g;',
  "  let lastIndex = 0;",
  "  let match: RegExpExecArray | null;",
  "  let keyIdx = 0;",
  "",
  "  while ((match = tokenRegex.exec(text)) !== null) {",
  "    if (match.index > lastIndex) {",
  "      parts.push(text.slice(lastIndex, match.index));",
  "    }",
  "    const token = match[0];",
  '    if (token.startsWith("**") && token.endsWith("**") && token.length > 4) {',
  "      parts.push(",
  '        <strong key={`b-${keyIdx++}`} className={`font-semibold ${accentClass}`}>',
  "          {token.slice(2, -2)}",
  "        </strong>",
  "      );",
  '    } else if (token.startsWith("*") && token.endsWith("*") && token.length > 2) {',
  "      parts.push(",
  '        <em key={`i-${keyIdx++}`} className="italic text-slate-200/95">',
  "          {token.slice(1, -1)}",
  "        </em>",
  "      );",
  '    } else if (token.startsWith("`") && token.endsWith("`") && token.length > 2) {',
  "      parts.push(",
  "        <code",
  "          key={`c-${keyIdx++}`}",
  '          className="rounded-md border border-slate-700/80 bg-slate-950/90 px-1.5 py-0.5 font-mono text-[11px] text-emerald-300"',
  "        >",
  "          {token.slice(1, -1)}",
  "        </code>",
  "      );",
  "    } else {",
  "      parts.push(token);",
  "    }",
  "    lastIndex = tokenRegex.lastIndex;",
  "  }",
  "",
  "  if (lastIndex < text.length) {",
  "    parts.push(text.slice(lastIndex));",
  "  }",
  "",
  "  return parts;",
  "}",
  "",
  "export function FormattedLlmResponse({",
  "  content,",
  '  className = "",',
  '  variant = "default",',
  "}: {",
  "  content: string | null | undefined;",
  "  className?: string;",
  "  variant?: ResponseVariant;",
  "}) {",
  "  if (!content) return null;",
  "",
  "  const variantStyle =",
  '    variant === "summary"',
  "      ? {",
  '          strong: "text-emerald-200",',
  '          heading: "text-emerald-300 border-emerald-800/60 bg-emerald-950/30",',
  '          bullet: "marker:text-emerald-400",',
  '          quote: "border-emerald-500/50 bg-emerald-950/20 text-emerald-100/90",',
  "        }",
  '      : variant === "followup"',
  "      ? {",
  '          strong: "text-amber-200",',
  '          heading: "text-amber-300 border-amber-800/60 bg-amber-950/30",',
  '          bullet: "marker:text-amber-400",',
  '          quote: "border-amber-500/50 bg-amber-950/20 text-amber-100/90",',
  "        }",
  '      : variant === "framing"',
  "      ? {",
  '          strong: "text-sky-200",',
  '          heading: "text-sky-300 border-sky-800/60 bg-sky-950/30",',
  '          bullet: "marker:text-sky-400",',
  '          quote: "border-sky-500/50 bg-sky-950/20 text-sky-100/90",',
  "        }",
  "      : {",
  '          strong: "text-white",',
  '          heading: "text-indigo-200 border-slate-700/70 bg-slate-800/50",',
  '          bullet: "marker:text-indigo-400",',
  '          quote: "border-indigo-500/40 bg-slate-800/40 text-slate-200",',
  "        };",
  "",
  "  const normalized = content",
  '    .replace(/\r\n/g, "\n")',
  '    .replace(/\n{3,}/g, "\n\n")',
  "    .trim();",
  "",
  '  const lines = normalized.split("\n");',
  "  const blocks: React.ReactNode[] = [];",
  "  let bulletItems: string[] = [];",
  "  let orderedItems: string[] = [];",
  "  let blockKey = 0;",
  "",
  "  const flushBullets = () => {",
  "    if (bulletItems.length === 0) return;",
  "    blocks.push(",
  "      <ul",
  "        key={`ul-${blockKey++}`}",
  "        className={`list-disc pl-5 space-y-2 my-2.5 ${variantStyle.bullet}`}",
  "      >",
  "        {bulletItems.map((item, idx) => (",
  '          <li key={`li-${idx}`} className="leading-relaxed text-slate-200/95">',
  "            {renderInlineFormatting(item, variantStyle.strong)}",
  "          </li>",
  "        ))}",
  "      </ul>",
  "    );",
  "    bulletItems = [];",
  "  };",
  "",
  "  const flushOrdered = () => {",
  "    if (orderedItems.length === 0) return;",
  "    blocks.push(",
  "      <ol",
  "        key={`ol-${blockKey++}`}",
  "        className={`list-decimal pl-5 space-y-2 my-2.5 ${variantStyle.bullet}`}",
  "      >",
  "        {orderedItems.map((item, idx) => (",
  '          <li key={`oli-${idx}`} className="leading-relaxed text-slate-200/95">',
  "            {renderInlineFormatting(item, variantStyle.strong)}",
  "          </li>",
  "        ))}",
  "      </ol",
  "    );",
  "    orderedItems = [];",
  "  };",
  "",
  "  for (const rawLine of lines) {",
  "    const trimmed = rawLine.trim();",
  "    if (!trimmed) {",
  "      flushBullets();",
  "      flushOrdered();",
  "      continue;",
  "    }",
  "",
  "    const headingMatch = trimmed.match(/^#{1,6}\s+(.*)$/);",
  "    if (headingMatch) {",
  "      flushBullets();",
  "      flushOrdered();",
  "      blocks.push(",
  "        <div",
  "          key={`h-${blockKey++}`}",
  "          className={`mt-3 mb-1.5 rounded-lg border px-3 py-1.5 text-xs font-semibold uppercase tracking-wide ${variantStyle.heading}`}",
  "        >",
  "          {renderInlineFormatting(headingMatch[1], variantStyle.strong)}",
  "        </div>",
  "      );",
  "      continue;",
  "    }",
  "",
  "    const quoteMatch = trimmed.match(/^>\s?(.*)$/);",
  "    if (quoteMatch) {",
  "      flushBullets();",
  "      flushOrdered();",
  "      blocks.push(",
  "        <blockquote",
  "          key={`q-${blockKey++}`}",
  "          className={`my-2.5 rounded-r-lg border-l-2 px-3.5 py-2 text-sm italic ${variantStyle.quote}`}",
  "        >",
  "          {renderInlineFormatting(quoteMatch[1], variantStyle.strong)}",
  "        </blockquote>",
  "      );",
  "      continue;",
  "    }",
  "",
  "    const unorderedMatch = trimmed.match(/^(?:[-*•]+)\s+(.*)$/);",
  "    if (unorderedMatch) {",
  "      flushOrdered();",
  "      bulletItems.push(unorderedMatch[1]);",
  "      continue;",
  "    }",
  "",
  "    const orderedMatch = trimmed.match(/^\d+[.)]\s+(.*)$/);",
  "    if (orderedMatch) {",
  "      flushBullets();",
  "      orderedItems.push(orderedMatch[1]);",
  "      continue;",
  "    }",
  "",
  "    flushBullets();",
  "    flushOrdered();",
  "    blocks.push(",
  '      <p key={`p-${blockKey++}`} className="leading-relaxed my-2 text-slate-200/95">',
  "        {renderInlineFormatting(trimmed, variantStyle.strong)}",
  "      </p>",
  "    );",
  "  }",
  "",
  "  flushBullets();",
  "  flushOrdered();",
  "",
  "  return <div className={`space-y-1.5 ${className}`}>{blocks}</div>;",
  "}"
)
[System.IO.File]::WriteAllText($fmtPath, ($fmtLines -join "`n") + "`n", $utf8NoBom)

# 2. Ecrire PageFooter.tsx connecte a public.ui_translations + heure allemande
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

# 3. Mettre a jour chaque page ligne par ligne (sans toucher au reste du code)
foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $outLines = New-Object System.Collections.Generic.List[string]
  $hasFooterImport = $false
  $hasFmtImport = $false
  $langVar = if ($pKey -eq "hall-of-fame") { "lang" } else { "uiLang" }
  $footerTag = ('<PageFooter pageKey="{0}" lang={{{1}}} />' -f $pKey, $langVar)

  foreach ($ln in $lines) {
    $tr = $ln.Trim()

    if ($tr -eq 'import { PageFooter } from "@/components/PageFooter";') {
      $hasFooterImport = $true
    }
    if ($tr -eq 'import { FormattedLlmResponse } from "@/components/FormattedLlmResponse";') {
      $hasFmtImport = $true
    }

    # Supprimer les options de langue de/es en dur si presentes
    if ($tr -eq '<option value="de">Deutsch</option>' -or $tr -eq '<option value="es">Español</option>') {
      continue
    }
    # Supprimer les anciens PageFooter pour les reposer proprement avant chaque </main>
    if ($tr.StartsWith("<PageFooter ")) {
      continue
    }

    $cur = $ln

    # Convertir les blocs bruts de reponse LLM dans page.tsx vers FormattedLlmResponse
    if ($pKey -eq "home") {
      $cur = $cur.Replace('<p className="text-sm whitespace-pre-line">{framing}</p>', '<FormattedLlmResponse content={framing} variant="framing" className="text-sm" />')
      $cur = $cur.Replace('<p className="text-sm whitespace-pre-line">{entry.text}</p>', '<FormattedLlmResponse content={entry.text} variant="turn" className="text-sm" />')
      $cur = $cur.Replace('<p className="text-sm whitespace-pre-line">{card.turn1}</p>', '<FormattedLlmResponse content={card.turn1} variant="turn" className="text-sm" />')
      $cur = $cur.Replace('<p className="text-sm whitespace-pre-line">{card.turn2}</p>', '<FormattedLlmResponse content={card.turn2} variant="turn" className="text-sm" />')
      $cur = $cur.Replace('<p className="text-sm whitespace-pre-line">{followUp}</p>', '<FormattedLlmResponse content={followUp} variant="followup" className="text-sm" />')
      $cur = $cur.Replace('<p className="text-sm whitespace-pre-line">{summary}</p>', '<FormattedLlmResponse content={summary} variant="summary" className="text-sm" />')
    }

    if ($pKey -eq "profil") {
      $cur = $cur.Replace('{saving ? "Enregistrement en cours..." : t.saveProfileBtn}', '{saving ? (uiLang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}')
      $cur = $cur.Replace('{saving ? (lang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}', '{saving ? (uiLang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}')
    }

    if ($tr -eq "</main>") {
      $indent = ""
      if ($cur -match '^([ \t]*)</main>') {
        $indent = $matches[1]
      }
      $outLines.Add($indent + "  " + $footerTag)
    }

    $outLines.Add($cur)
  }

  # Inserer les imports manquants juste apres "use client";
  $finalArr = $outLines.ToArray()
  $toInsertTop = New-Object System.Collections.Generic.List[string]
  if (-not $hasFooterImport) {
    $toInsertTop.Add('import { PageFooter } from "@/components/PageFooter";')
  }
  if ($pKey -eq "home" -and -not $hasFmtImport) {
    $toInsertTop.Add('import { FormattedLlmResponse } from "@/components/FormattedLlmResponse";')
  }

  if ($toInsertTop.Count -gt 0) {
    $withImports = New-Object System.Collections.Generic.List[string]
    $inserted = $false
    foreach ($l in $finalArr) {
      $withImports.Add($l)
      if (-not $inserted -and $l.Trim() -eq '"use client";') {
        $withImports.Add("")
        foreach ($imp in $toInsertTop) {
          $withImports.Add($imp)
        }
        $inserted = $true
      }
    }
    if (-not $inserted) {
      foreach ($imp in $toInsertTop) {
        $withImports.Insert(0, $imp)
      }
    }
    $finalArr = $withImports.ToArray()
  }

  [System.IO.File]::WriteAllText($pPath, ($finalArr -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey mis a jour." -ForegroundColor Green
}

# 4. Ecrire les horodatages finaux en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - Horodatages mis a jour dans $tsLibPath." -ForegroundColor Green