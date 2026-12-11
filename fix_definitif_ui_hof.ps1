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

Write-Host "Correction definitive formatage LLM, bilan orchestrateur/points et Hall of Fame..." -ForegroundColor Cyan

# 1. Composant de mise en forme propre des reponses LLM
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
        <strong key={`b-${keyIdx++}`} className="font-semibold text-white">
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
          className="rounded bg-slate-800 px-1.5 py-0.5 font-mono text-[11px] text-emerald-300"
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
        className="list-disc list-inside space-y-1 my-1.5"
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
      <p key={`p-${blockKey++}`} className="leading-relaxed my-1">
        {renderInlineFormatting(trimmed)}
      </p>
    );
  }

  flushBullets();

  return <div className={`space-y-1.5 ${className}`}>{blocks}</div>;
}
'@

Write-Utf8NoBom -RelPath "src\components\FormattedLlmResponse.tsx" -Content $formatterCode

# 2. Mise a jour de src/app/page.tsx
$pagePath = Join-Path $ProjectRoot "src\app\page.tsx"
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

  # S'assurer que "use client"; est en toute premiere ligne
  $pageRaw = $pageRaw -replace '^\s*"use client";?\r?\n', ''
  $pageRaw = $pageRaw -replace 'import\s+\{\s*FormattedLlmResponse\s*\}\s+from\s+"@/components/FormattedLlmResponse";\r?\n?', ''
  $pageRaw = '"use client";' + "`n`nimport { FormattedLlmResponse } from `"@/components/FormattedLlmResponse`";`n" + $pageRaw

  # Remplacer tout rendu direct de evaluationSummary, turn1, turn2, r.content, synthesis, judgeRationale
  $pageRaw = [System.Text.RegularExpressions.Regex]::Replace(
    $pageRaw,
    '<p([^>]*)>\s*\{evaluationSummary\}\s*</p>',
    '<div$1><FormattedLlmResponse content={evaluationSummary} /></div>'
  )
  $pageRaw = [System.Text.RegularExpressions.Regex]::Replace(
    $pageRaw,
    '<p([^>]*)>\s*\{p\.turn1\}\s*</p>',
    '<div$1><FormattedLlmResponse content={p.turn1} /></div>'
  )
  $pageRaw = [System.Text.RegularExpressions.Regex]::Replace(
    $pageRaw,
    '<p([^>]*)>\s*\{p\.turn2\}\s*</p>',
    '<div$1><FormattedLlmResponse content={p.turn2} /></div>'
  )
  $pageRaw = [System.Text.RegularExpressions.Regex]::Replace(
    $pageRaw,
    '<p([^>]*)>\s*\{r\.content\}\s*</p>',
    '<div$1><FormattedLlmResponse content={r.content} /></div>'
  )
  $pageRaw = [System.Text.RegularExpressions.Regex]::Replace(
    $pageRaw,
    '<p([^>]*)>\s*\{synthesis\}\s*</p>',
    '<div$1><FormattedLlmResponse content={synthesis} /></div>'
  )
  $pageRaw = [System.Text.RegularExpressions.Regex]::Replace(
    $pageRaw,
    '<p([^>]*)>\s*\{ev\.judgeRationale\}\s*</p>',
    '<div$1><FormattedLlmResponse content={ev.judgeRationale} /></div>'
  )

  # Injecter un bloc recapitulatif clair (Orchestrateur + Points par participant) des qu'on a des evaluations ou un resume
  if ($pageRaw -notmatch 'id="bilan-orchestrateur-points"') {
    $bilanBlock = @"
              {(evaluationSummary || (Array.isArray(evaluations) && evaluations.length > 0)) && (
                <div id="bilan-orchestrateur-points" className="mt-3 rounded-xl border border-amber-500/30 bg-slate-900/90 p-3 text-xs text-slate-200 space-y-2">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-semibold text-amber-300">
                      Orchestrateur LLM :{" "}
                      <span className="font-mono text-emerald-300">
                        {orchestratorModelUsed || selectedOrchestratorModel || "Automatique"}
                      </span>
                    </span>
                  </div>
                  {Array.isArray(evaluations) && evaluations.length > 0 && (
                    <div className="flex flex-wrap gap-2 pt-1">
                      {evaluations.map((ev, idxEv) => {
                        const ptsEarned =
                          typeof (ev as { pointsEarned?: number }).pointsEarned === "number"
                            ? (ev as { pointsEarned: number }).pointsEarned
                            : Math.round(Number(ev.persuasionScore || 0)) + (ev.isWinner ? 30 : 20);
                        return (
                          <span
                            key={`bilan-pts-${ev.participantIndex ?? idxEv}`}
                            className="rounded-lg border border-slate-700 bg-slate-950/90 px-2.5 py-1 text-[11px]"
                          >
                            <strong className="text-white">
                              {ev.participantLabel || `IA #${(ev.participantIndex ?? idxEv) + 1}`}
                            </strong>{" "}
                            <span className="text-slate-400">({ev.participantModel})</span> :{" "}
                            <span className="font-semibold text-indigo-300">+{ptsEarned} pts</span>{" "}
                            <span className="text-amber-300">({Number(ev.persuasionScore || 0).toFixed(1)}/100)</span>
                            {ev.isWinner ? <span className="ml-1 text-emerald-300 font-semibold">• Vainqueur</span> : null}
                          </span>
                        );
                      })}
                    </div>
                  )}
                </div>
              )}
"@
    $anchor = "const renderParticipantCard"
    $anchorIdx = $pageRaw.IndexOf($anchor)
    if ($anchorIdx -gt 0) {
      # Inserer juste avant la fin de la zone d'evaluation / synthese si possible, sinon avant renderParticipantCard
      $evalAnchor = "{evaluations.length > 0 && ("
      $evalIdx = $pageRaw.IndexOf($evalAnchor)
      if ($evalIdx -gt 0) {
        $pageRaw = $pageRaw.Substring(0, $evalIdx) + $bilanBlock + "`n`n              " + $pageRaw.Substring($evalIdx)
      } else {
        $pageRaw = $pageRaw.Substring(0, $anchorIdx) + $bilanBlock + "`n`n      " + $pageRaw.Substring($anchorIdx)
      }
    }
  }

  Write-Utf8NoBom -RelPath "src\app\page.tsx" -Content $pageRaw
}

# 3. Reecrire proprement src/app/hall-of-fame/page.tsx en UTF-8 sans BOM
$hofCode = @'
"use client";

import React, { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

interface EvaluationRow {
  id: string;
  session_id: string | null;
  participant_index: number | null;
  participant_model: string | null;
  participant_label: string | null;
  persuasion_score: number | null;
  is_winner: boolean | null;
  judge_rationale: string | null;
  created_at: string | null;
}

interface ModelRankingItem {
  model: string;
  avgScore: number;
  evaluationsCount: number;
  winsCount: number;
  winRate: number;
  totalPoints: number;
}

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [lang, setLang] = useState<UiLang>("fr");
  const [evaluations, setEvaluations] = useState<EvaluationRow[]>([]);
  const [ranking, setRanking] = useState<ModelRankingItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  useEffect(() => {
    try {
      const saved = window.localStorage.getItem("ai_arena_lang") as UiLang | null;
      if (saved && saved in UI_TEXT) {
        setLang(saved);
      }
    } catch {
      // ignorer
    }
  }, []);

  const handleLangChange = (nextLang: UiLang) => {
    setLang(nextLang);
    try {
      window.localStorage.setItem("ai_arena_lang", nextLang);
    } catch {
      // ignorer
    }
  };

  const loadHallOfFame = useCallback(async () => {
    setLoading(true);
    setErrorMsg(null);
    try {
      const { data, error } = await supabase
        .from("debate_evaluations")
        .select("*")
        .order("created_at", { ascending: false })
        .limit(300);

      if (error) {
        setErrorMsg(error.message);
        setEvaluations([]);
        setRanking([]);
        return;
      }

      const rows = (data || []) as EvaluationRow[];
      setEvaluations(rows);

      const map = new Map<
        string,
        { scoreSum: number; count: number; wins: number; points: number }
      >();

      for (const row of rows) {
        const modelName = row.participant_model || "Modèle inconnu";
        const score = Number(row.persuasion_score ?? 0);
        const won = Boolean(row.is_winner);
        const pts = Math.round(score) + (won ? 30 : 20);

        const cur = map.get(modelName) || {
          scoreSum: 0,
          count: 0,
          wins: 0,
          points: 0,
        };
        cur.scoreSum += score;
        cur.count += 1;
        cur.wins += won ? 1 : 0;
        cur.points += pts;
        map.set(modelName, cur);
      }

      const computed: ModelRankingItem[] = Array.from(map.entries())
        .map(([model, agg]) => ({
          model,
          avgScore: agg.count > 0 ? Number((agg.scoreSum / agg.count).toFixed(1)) : 0,
          evaluationsCount: agg.count,
          winsCount: agg.wins,
          winRate: agg.count > 0 ? Math.round((agg.wins / agg.count) * 100) : 0,
          totalPoints: agg.points,
        }))
        .sort((a, b) => b.totalPoints - a.totalPoints || b.avgScore - a.avgScore);

      setRanking(computed);
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : "Erreur de chargement");
    } finally {
      setLoading(false);
    }
  }, [supabase]);

  useEffect(() => {
    void loadHallOfFame();
  }, [loadHallOfFame]);

  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 px-4 py-8">
      <div className="mx-auto max-w-6xl space-y-6">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-4">
          <div>
            <h1 className="text-2xl font-bold text-white">Hall of Fame</h1>
            <p className="text-sm text-slate-400">
              Classement des modèles, points accumulés et historique des évaluations.
            </p>
          </div>

          <div className="flex items-center gap-3">
            <select
              aria-label="Langue"
              value={lang}
              onChange={(e) => handleLangChange(e.target.value as UiLang)}
              className="rounded-lg border border-slate-700 bg-slate-900 px-3 py-1.5 text-sm text-slate-100"
            >
              <option value="fr">Français</option>
              <option value="en">English</option>
              <option value="de">Deutsch</option>
              <option value="es">Español</option>
            </select>

            <Link
              href="/"
              className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-500"
            >
              Retour à l&apos;arène
            </Link>
          </div>
        </header>

        {errorMsg && (
          <div className="rounded-xl border border-rose-500/40 bg-rose-950/50 p-4 text-sm text-rose-200">
            {errorMsg}
          </div>
        )}

        {loading ? (
          <p className="text-sm text-slate-400">Chargement du classement...</p>
        ) : (
          <>
            <section className="rounded-2xl border border-slate-800 bg-slate-900/70 p-5">
              <h2 className="mb-4 text-lg font-semibold text-amber-300">
                Classement général par points
              </h2>

              {ranking.length === 0 ? (
                <p className="text-sm text-slate-400">
                  Aucune évaluation enregistrée pour le moment.
                </p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-left text-sm">
                    <thead>
                      <tr className="border-b border-slate-800 text-slate-400">
                        <th className="py-2 pr-4">#</th>
                        <th className="py-2 pr-4">Modèle</th>
                        <th className="py-2 pr-4">Points</th>
                        <th className="py-2 pr-4">Score moyen</th>
                        <th className="py-2 pr-4">Victoires</th>
                        <th className="py-2 pr-4">Taux victoire</th>
                        <th className="py-2">Évaluations</th>
                      </tr>
                    </thead>
                    <tbody>
                      {ranking.map((item, idx) => (
                        <tr key={item.model} className="border-b border-slate-800/60">
                          <td className="py-2.5 pr-4 font-semibold text-amber-300">
                            {idx + 1}
                          </td>
                          <td className="py-2.5 pr-4 font-mono text-xs text-slate-100">
                            {item.model}
                          </td>
                          <td className="py-2.5 pr-4 font-semibold text-indigo-300">
                            {item.totalPoints} pts
                          </td>
                          <td className="py-2.5 pr-4">{item.avgScore}/100</td>
                          <td className="py-2.5 pr-4">{item.winsCount}</td>
                          <td className="py-2.5 pr-4">{item.winRate}%</td>
                          <td className="py-2.5">{item.evaluationsCount}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>

            <section className="rounded-2xl border border-slate-800 bg-slate-900/70 p-5 space-y-3">
              <h2 className="text-lg font-semibold text-emerald-300">
                Dernières évaluations ({evaluations.length})
              </h2>

              {evaluations.length === 0 ? (
                <p className="text-sm text-slate-400">
                  Aucune évaluation enregistrée pour le moment.
                </p>
              ) : (
                <div className="space-y-2">
                  {evaluations.slice(0, 30).map((ev) => {
                    const score = Number(ev.persuasion_score ?? 0);
                    const won = Boolean(ev.is_winner);
                    const pts = Math.round(score) + (won ? 30 : 20);
                    return (
                      <div
                        key={ev.id}
                        className="rounded-xl border border-slate-800 bg-slate-950/70 p-3 text-xs"
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div>
                            <strong className="text-white">
                              {ev.participant_label || "Participant"}
                            </strong>{" "}
                            <span className="font-mono text-slate-400">
                              ({ev.participant_model || "Modèle"})
                            </span>
                          </div>
                          <div className="flex items-center gap-3">
                            <span className="font-semibold text-indigo-300">
                              +{pts} pts
                            </span>
                            <span className="text-amber-300">
                              {score.toFixed(1)}/100
                            </span>
                            {won && (
                              <span className="rounded bg-emerald-500/20 px-2 py-0.5 text-emerald-300 font-semibold">
                                Vainqueur
                              </span>
                            )}
                          </div>
                        </div>
                        {ev.judge_rationale && (
                          <p className="mt-1.5 text-slate-300">{ev.judge_rationale}</p>
                        )}
                      </div>
                    );
                  })}
                </div>
              )}
            </section>
          </>
        )}
      </div>
    </main>
  );
}
'@

Write-Utf8NoBom -RelPath "src\app\hall-of-fame\page.tsx" -Content $hofCode

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}
