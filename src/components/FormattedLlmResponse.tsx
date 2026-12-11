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

    const bulletMatch = trimmed.match(/^(?:[-*â€¢]+|\d+[.)])\s+(.*)$/);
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