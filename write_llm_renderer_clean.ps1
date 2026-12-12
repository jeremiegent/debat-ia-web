$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$fmtPath = Join-Path $projectRoot "src\components\FormattedLlmResponse.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$fmtDir = Split-Path -Parent $fmtPath
if (-not (Test-Path $fmtDir)) {
  New-Item -ItemType Directory -Path $fmtDir -Force | Out-Null
}

$tsxCode = @'
"use client";

import React from "react";

export type ResponseVariant = "default" | "framing" | "turn" | "followup" | "summary";

function renderInlineFormatting(text: string, accentClass: string): React.ReactNode[] {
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
        <strong key={`b-${keyIdx++}`} className={`font-semibold ${accentClass}`}>
          {token.slice(2, -2)}
        </strong>
      );
    } else if (token.startsWith("*") && token.endsWith("*") && token.length > 2) {
      parts.push(
        <em key={`i-${keyIdx++}`} className="italic text-slate-200/95">
          {token.slice(1, -1)}
        </em>
      );
    } else if (token.startsWith("`") && token.endsWith("`") && token.length > 2) {
      parts.push(
        <code
          key={`c-${keyIdx++}`}
          className="rounded-md border border-slate-700/80 bg-slate-950/90 px-1.5 py-0.5 font-mono text-[11px] text-emerald-300"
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
  variant = "default",
}: {
  content: string | null | undefined;
  className?: string;
  variant?: ResponseVariant;
}) {
  if (!content) return null;

  const variantStyle =
    variant === "summary"
      ? {
          strong: "text-emerald-200",
          heading: "text-emerald-300 border-emerald-800/60 bg-emerald-950/30",
          bullet: "marker:text-emerald-400",
          quote: "border-emerald-500/50 bg-emerald-950/20 text-emerald-100/90",
        }
      : variant === "followup"
      ? {
          strong: "text-amber-200",
          heading: "text-amber-300 border-amber-800/60 bg-amber-950/30",
          bullet: "marker:text-amber-400",
          quote: "border-amber-500/50 bg-amber-950/20 text-amber-100/90",
        }
      : variant === "framing"
      ? {
          strong: "text-sky-200",
          heading: "text-sky-300 border-sky-800/60 bg-sky-950/30",
          bullet: "marker:text-sky-400",
          quote: "border-sky-500/50 bg-sky-950/20 text-sky-100/90",
        }
      : {
          strong: "text-white",
          heading: "text-indigo-200 border-slate-700/70 bg-slate-800/50",
          bullet: "marker:text-indigo-400",
          quote: "border-indigo-500/40 bg-slate-800/40 text-slate-200",
        };

  const normalized = content
    .replace(/\r\n/g, "\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim();

  const lines = normalized.split("\n");
  const blocks: React.ReactNode[] = [];
  let bulletItems: string[] = [];
  let orderedItems: string[] = [];
  let blockKey = 0;

  const flushBullets = () => {
    if (bulletItems.length === 0) return;
    blocks.push(
      <ul
        key={`ul-${blockKey++}`}
        className={`list-disc pl-5 space-y-2 my-2.5 ${variantStyle.bullet}`}
      >
        {bulletItems.map((item, idx) => (
          <li key={`li-${idx}`} className="leading-relaxed text-slate-200/95">
            {renderInlineFormatting(item, variantStyle.strong)}
          </li>
        ))}
      </ul>
    );
    bulletItems = [];
  };

  const flushOrdered = () => {
    if (orderedItems.length === 0) return;
    blocks.push(
      <ol
        key={`ol-${blockKey++}`}
        className={`list-decimal pl-5 space-y-2 my-2.5 ${variantStyle.bullet}`}
      >
        {orderedItems.map((item, idx) => (
          <li key={`oli-${idx}`} className="leading-relaxed text-slate-200/95">
            {renderInlineFormatting(item, variantStyle.strong)}
          </li>
        ))}
      </ol>
    );
    orderedItems = [];
  };

  for (const rawLine of lines) {
    const trimmed = rawLine.trim();
    if (!trimmed) {
      flushBullets();
      flushOrdered();
      continue;
    }

    const headingMatch = trimmed.match(/^#{1,6}\s+(.*)$/);
    if (headingMatch) {
      flushBullets();
      flushOrdered();
      blocks.push(
        <div
          key={`h-${blockKey++}`}
          className={`mt-3 mb-1.5 rounded-lg border px-3 py-1.5 text-xs font-semibold uppercase tracking-wide ${variantStyle.heading}`}
        >
          {renderInlineFormatting(headingMatch[1], variantStyle.strong)}
        </div>
      );
      continue;
    }

    const quoteMatch = trimmed.match(/^>\s?(.*)$/);
    if (quoteMatch) {
      flushBullets();
      flushOrdered();
      blocks.push(
        <blockquote
          key={`q-${blockKey++}`}
          className={`my-2.5 rounded-r-lg border-l-2 px-3.5 py-2 text-sm italic ${variantStyle.quote}`}
        >
          {renderInlineFormatting(quoteMatch[1], variantStyle.strong)}
        </blockquote>
      );
      continue;
    }

    const unorderedMatch = trimmed.match(/^(?:[-*•]+)\s+(.*)$/);
    if (unorderedMatch) {
      flushOrdered();
      bulletItems.push(unorderedMatch[1]);
      continue;
    }

    const orderedMatch = trimmed.match(/^\d+[.)]\s+(.*)$/);
    if (orderedMatch) {
      flushBullets();
      orderedItems.push(orderedMatch[1]);
      continue;
    }

    flushBullets();
    flushOrdered();
    blocks.push(
      <p key={`p-${blockKey++}`} className="leading-relaxed my-2 text-slate-200/95">
        {renderInlineFormatting(trimmed, variantStyle.strong)}
      </p>
    );
  }

  flushBullets();
  flushOrdered();

  return <div className={`space-y-1.5 ${className}`}>{blocks}</div>;
}
'@

[System.IO.File]::WriteAllText($fmtPath, ($tsxCode -replace "`r`n", "`n").TrimStart("`n") + "`n", $utf8NoBom)
Write-Host "OK - FormattedLlmResponse.tsx ecrit en UTF-8 sans BOM." -ForegroundColor Green
'@

$selfPath = Join-Path $projectRoot "write_llm_renderer_clean.ps1"
[System.IO.File]::WriteAllText($selfPath, ($scriptText -replace "`r`n", "`n").TrimStart("`n"), $utf8NoBom)