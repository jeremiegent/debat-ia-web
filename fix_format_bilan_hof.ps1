$ErrorActionPreference = "Stop"
$ProjectRoot = "C:\debat-ia-web"

function Write-Utf8NoBom {
  param(
    [string]$RelPath,
    [string]$Content
  )
  $FullPath = Join-Path -Path $ProjectRoot -ChildPath $RelPath
  $Parent = Split-Path -Parent $FullPath
  if (-not (Test-Path $Parent)) {
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
  }
  $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
  Write-Host "  [OK] $RelPath" -ForegroundColor Green
}

Write-Host "Mise a jour formatage LLM, bilan orchestrateur/points et encodage Hall of Fame..." -ForegroundColor Cyan

# 1. Utilitaire de formatage propre des reponses LLM (sans ### ou ** bruts)
$formatterCode = @'
import React from "react";

function renderInlineFormatting(text: string): React.ReactNode[] {
  const parts: React.ReactNode[] = [];
  const tokenRegex = /(\*\*[^*]+\*\*|\*[^*\s][^*]*\*|`[^`]+`)/g;
  let lastIndex = 0;
  let match: RegExpExecArray | null;
  let keyIdx = 0;

  while ((match = tokenRegex.exec(text)) !== null) {
    if (match.index > lastIndex) {
      parts.push(text.slice(lastIndex, match.index));
    }
    const token = match[0];
    if (token.startsWith("**") && token.endsWith("**") && token.length > 4) {
      parts.push(
        <strong key={`b-${keyIdx++}`} className="font-semibold text-slate-100">
          {token.slice(2, -2)}
        </strong>
      );
    } else if (token.startsWith("*") && token.endsWith("*") && token.length > 2) {
      parts.push(
        <em key={`i-${keyIdx++}`} className="italic text-slate-200">
          {token.slice(1, -1)}
        </em>
      );
    } else if (token.startsWith("`") && token.endsWith("`") && token.length > 2) {
      parts.push(
        <code
          key={`c-${keyIdx++}`}
          className="rounded bg-slate-800/90 px-1.5 py-0.5 font-mono text-[11px] text-emerald-300"
        >
          {token.slice(1, -1)}
        </code>
      );
    } else {
      parts.push(token);
    }
    lastIndex = tokenRegex.lastIndex;
  }

  if (lastIndex < text.length) {
    parts.push(text.slice(lastIndex));
  }

  return parts;
}

export function FormattedLlmResponse({
  content,
  className = "",
}: {
  content: string | null | undefined;
  className?: string;
}) {
  if (!content) return null;

  const normalized = content
    .replace(/\r\n/g, "\n")
    .replace(/^\s*#{1,6}\s+/gm, "")
    .replace(/\n{3,}/g, "\n\n")
    .trim();

  const lines = normalized.split("\n");
  const blocks: React.ReactNode[] = [];
  let bulletItems: string[] = [];
  let blockKey = 0;

  const flushBullets = () => {
    if (bulletItems.length === 0) return;
    blocks.push(
      <ul
        key={`ul-${blockKey++}`}
        className="list-disc list-inside space-y-1 my-1.5 text-slate-200"
      >
        {bulletItems.map((item, idx) => (
          <li key={`li-${idx}`} className="leading-relaxed">
            {renderInlineFormatting(item)}
          </li>
        ))}
      </ul>
    );
    bulletItems = [];
  };

  for (const rawLine of lines) {
    const trimmed = rawLine.trim();
    if (!trimmed) {
      flushBullets();
      continue;
    }

    const bulletMatch = trimmed.match(/^(?:[-*•]+|\d+[.)])\s+(.*)$/);
    if (bulletMatch) {
      bulletItems.push(bulletMatch[1]);
      continue;
    }

    flushBullets();
    blocks.push(
      <p key={`p-${blockKey++}`} className="leading-relaxed my-1 text-slate-200">
        {renderInlineFormatting(trimmed)}
      </p>
    );
  }

  flushBullets();

  return <div className={`space-y-1.5 ${className}`}>{blocks}</div>;
}
'@

Write-Utf8NoBom -RelPath "src\components\FormattedLlmResponse.tsx" -Content $formatterCode

# 2. Mise a jour de src/app/page.tsx pour :
#    - afficher le nom du LLM orchestrateur et les points de chaque participant dans le bilan final
#    - utiliser FormattedLlmResponse pour les tours, relances, synthese et evaluations
$pagePath = Join-Path $ProjectRoot "src\app\page.tsx"
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

  if ($pageRaw -notmatch "FormattedLlmResponse") {
    $pageRaw =
      'import { FormattedLlmResponse } from "@/components/FormattedLlmResponse";' +
      "`n" +
      $pageRaw
  }

  # Injecter un bloc de bilan explicite (Orchestrateur + Points par participant) dans evaluationSummary
  $marker = "{evaluationSummary && ("
  $idx = $pageRaw.IndexOf($marker)
  if ($idx -ge 0 -and $pageRaw -notmatch "data-testid=`"bilan-orchestrateur-points`"") {
    $afterMarker = $pageRaw.IndexOf(")", $idx)
    if ($afterMarker -gt $idx) {
      $firstDivEnd = $pageRaw.IndexOf(">", $afterMarker)
      if ($firstDivEnd -gt $afterMarker) {
        $injectBilan = @"

                  <div data-testid="bilan-orchestrateur-points" className="mt-3 pt-3 border-t border-amber-500/20 text-xs text-slate-200 space-y-2">
                    <p>
                      <span className="text-amber-300 font-semibold">LLM Orchestrateur :</span>{" "}
                      <span className="font-mono text-emerald-300">
                        {orchestratorModelUsed || selectedOrchestratorModel || "Automatique"}
                      </span>
                    </p>
                    {Array.isArray(evaluations) && evaluations.length > 0 && (
                      <div className="flex flex-wrap gap-2">
                        {evaluations.map((ev, idxEv) => {
                          const ptsVal =
                            typeof (ev as { pointsEarned?: number }).pointsEarned === "number"
                              ? (ev as { pointsEarned: number }).pointsEarned
                              : Math.round(Number(ev.persuasionScore || 0)) + (ev.isWinner ? 30 : 20);
                          return (
                            <span
                              key={`pts-bilan-${ev.participantIndex ?? idxEv}`}
                              className="rounded-md bg-slate-900/95 border border-slate-700/80 px-2.5 py-1 text-[11px]"
                            >
                              <strong className="text-slate-100">{ev.participantLabel || `IA #${(ev.participantIndex ?? idxEv) + 1}`}</strong>{" "}
                              <span className="text-slate-400">({ev.participantModel})</span> :{" "}
                              <span className="font-semibold text-indigo-300">+{ptsVal} pts</span>{" "}
                              <span className="text-amber-300">({Number(ev.persuasionScore || 0).toFixed(1)}/100)</span>
                            </span>
                          );
                        })}
                      </div>
                    )}
                  </div>
"@
        $pageRaw =
          $pageRaw.Substring(0, $firstDivEnd + 1) +
          $injectBilan +
          $pageRaw.Substring($firstDivEnd + 1)
      }
    }
  }

  # Remplacer l'affichage brut de evaluationSummary par FormattedLlmResponse
  $pageRaw = $pageRaw.Replace(
    "<p className=""text-xs text-amber-100/90 whitespace-pre-wrap"">{evaluationSummary}</p>",
    "<FormattedLlmResponse content={evaluationSummary} className=""text-xs text-amber-100/90"" />"
  )
  $pageRaw = $pageRaw.Replace(
    "<p className=""text-xs text-slate-200 whitespace-pre-wrap"">{p.turn1}</p>",
    "<FormattedLlmResponse content={p.turn1} className=""text-xs text-slate-200"" />"
  )
  $pageRaw = $pageRaw.Replace(
    "<p className=""text-xs text-slate-200 whitespace-pre-wrap"">{p.turn2}</p>",
    "<FormattedLlmResponse content={p.turn2} className=""text-xs text-slate-200"" />"
  )
  $pageRaw = $pageRaw.Replace(
    "<p className=""text-[11px] text-slate-300 whitespace-pre-wrap"">{r.content}</p>",
    "<FormattedLlmResponse content={r.content} className=""text-[11px] text-slate-300"" />"
  )
  $pageRaw = $pageRaw.Replace(
    "<p className=""text-xs text-slate-200 whitespace-pre-wrap"">{synthesis}</p>",
    "<FormattedLlmResponse content={synthesis} className=""text-xs text-slate-200"" />"
  )
  $pageRaw = $pageRaw.Replace(
    "<p className=""text-[11px] text-slate-400"">{ev.judgeRationale}</p>",
    "<FormattedLlmResponse content={ev.judgeRationale} className=""text-[11px] text-slate-400"" />"
  )

  Write-Utf8NoBom -RelPath "src\app\page.tsx" -Content $pageRaw
}

# 3. Reecrire src/app/hall-of-fame/page.tsx en UTF-8 propre sans BOM
$hofPath = Join-Path $ProjectRoot "src\app\hall-of-fame\page.tsx"
if (Test-Path $hofPath) {
  $hofRaw = [System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)
  Write-Utf8NoBom -RelPath "src\app\hall-of-fame\page.tsx" -Content $hofRaw
}

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}
