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

Write-Host "Mise a jour scoring, orchestrateur visible, encodage UTF-8 et Hall of Fame..." -ForegroundColor Cyan

# 1. src/lib/scoring.ts
$scoringCode = @'
export interface PointsCalculationInput {
  persuasionScore: number;
  isWinner: boolean;
  mode?: string | null;
}

export interface PointsCalculationResult {
  baseParticipationPoints: number;
  persuasionPoints: number;
  victoryBonusPoints: number;
  pointsEarned: number;
}

export function computeArenaPoints(
  input: PointsCalculationInput
): PointsCalculationResult {
  const clampedScore = Math.max(0, Math.min(100, Number(input.persuasionScore) || 0));
  const isDuel = input.mode === "dialogue";

  const baseParticipationPoints = isDuel ? 15 : 20;
  const persuasionPoints = Math.round(clampedScore * (isDuel ? 1.2 : 1.0));
  const victoryBonusPoints = input.isWinner ? (isDuel ? 35 : 30) : 0;

  return {
    baseParticipationPoints,
    persuasionPoints,
    victoryBonusPoints,
    pointsEarned: baseParticipationPoints + persuasionPoints + victoryBonusPoints,
  };
}
'@

Write-Utf8NoBom -RelPath "src\lib\scoring.ts" -Content $scoringCode

# 2. src/app/hall-of-fame/page.tsx
$hofCode = @'
"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import { computeArenaPoints } from "@/lib/scoring";
import {
  KNOWLEDGE_TAXONOMY,
  getDomainLabel,
  getSubdomainLabel,
  inferTaxonomyFromTopicHeuristic,
  normalizeDomainId,
  normalizeSubdomainId,
} from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";
import type { User } from "@supabase/supabase-js";

interface EvaluationRow {
  id: string;
  debate_id: string;
  domain_id?: string | null;
  subdomain_id?: string | null;
  mode?: string | null;
  orchestrator_model?: string | null;
  participant_model: string;
  participant_label?: string | null;
  persuasion_score: number;
  is_winner: boolean;
  judge_rationale?: string | null;
  created_at?: string;
  debates?: {
    topic?: string | null;
    domain?: string | null;
    subdomain?: string | null;
    domain_id?: string | null;
    subdomain_id?: string | null;
    mode?: string | null;
  } | null;
}

interface ModelRankingItem {
  model: string;
  avgScore: number;
  totalPoints: number;
  evaluationsCount: number;
  winsCount: number;
  winRate: number;
}

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const t = UI_TEXT[uiLang];

  const [user, setUser] = useState<User | null>(null);
  const [loadingAuth, setLoadingAuth] = useState(true);
  const [loadingData, setLoadingData] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const [domainFilter, setDomainFilter] = useState<string>("all");
  const [subdomainFilter, setSubdomainFilter] = useState<string>("all");
  const [modeFilter, setModeFilter] = useState<string>("all");

  const [rankings, setRankings] = useState<ModelRankingItem[]>([]);
  const [recentEvaluations, setRecentEvaluations] = useState<EvaluationRow[]>([]);

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }

    supabase.auth.getSession().then(({ data }) => {
      setUser(data.session?.user ?? null);
      setLoadingAuth(false);
    });

    const { data: listener } = supabase.auth.onAuthStateChange(
      (_event, session) => {
        setUser(session?.user ?? null);
        setLoadingAuth(false);
      }
    );

    return () => {
      listener.subscription.unsubscribe();
    };
  }, [supabase]);

  function handleLangChange(nextLang: UiLang) {
    setUiLang(nextLang);
    localStorage.setItem("debat_ui_lang", nextLang);
  }

  const loadHallOfFame = useCallback(async () => {
    setLoadingData(true);
    setErrorMsg(null);
    try {
      let query = supabase
        .from("debate_evaluations")
        .select(
          "id, debate_id, orchestrator_model, participant_model, participant_label, persuasion_score, is_winner, judge_rationale, created_at, debates(topic, domain, subdomain, mode)"
        )
        .order("created_at", { ascending: false })
        .limit(200);

      let { data, error } = await query;

      if (error) {
        const fallbackQuery = await supabase
          .from("debate_evaluations")
          .select(
            "id, debate_id, orchestrator_model, participant_model, participant_label, persuasion_score, is_winner, judge_rationale"
          )
          .limit(200);
        data = fallbackQuery.data as typeof data;
        error = fallbackQuery.error;
      }

      if (error) {
        setErrorMsg(error.message);
        setRankings([]);
        setRecentEvaluations([]);
        return;
      }

      const rawRows: EvaluationRow[] = Array.isArray(data)
        ? (data as unknown as EvaluationRow[])
        : [];

      const enrichedRows = rawRows.map((r) => {
        const topicStr = r.debates?.topic || "";
        const heuristic = inferTaxonomyFromTopicHeuristic(topicStr);
        const domId = normalizeDomainId(
          r.domain_id || r.debates?.domain_id || r.debates?.domain || heuristic.domainId
        );
        const subId = normalizeSubdomainId(
          domId,
          r.subdomain_id || r.debates?.subdomain_id || r.debates?.subdomain || heuristic.subdomainId
        );
        const resolvedMode = r.mode || r.debates?.mode || "debate";
        return {
          ...r,
          domain_id: domId,
          subdomain_id: subId,
          mode: resolvedMode,
        };
      });

      const filteredRows = enrichedRows.filter((r) => {
        if (domainFilter !== "all" && r.domain_id !== domainFilter) return false;
        if (subdomainFilter !== "all" && r.subdomain_id !== subdomainFilter) {
          return false;
        }
        if (modeFilter !== "all" && r.mode !== modeFilter) return false;
        return true;
      });

      setRecentEvaluations(filteredRows.slice(0, 30));

      const byModel = new Map<
        string,
        Array<{ score: number; isWinner: boolean; mode: string }>
      >();
      for (const r of filteredRows) {
        const modelName = (r.participant_model || "unknown").trim();
        const scoreNum = Number(r.persuasion_score);
        if (Number.isNaN(scoreNum)) continue;
        const list = byModel.get(modelName) ?? [];
        list.push({
          score: scoreNum,
          isWinner: Boolean(r.is_winner),
          mode: r.mode || "debate",
        });
        byModel.set(modelName, list);
      }

      const computed: ModelRankingItem[] = Array.from(byModel.entries())
        .map(([model, list]) => {
          const avgScore = Number(
            (list.reduce((acc, x) => acc + x.score, 0) / list.length).toFixed(2)
          );
          const totalPoints = list.reduce(
            (acc, x) =>
              acc +
              computeArenaPoints({
                persuasionScore: x.score,
                isWinner: x.isWinner,
                mode: x.mode,
              }).pointsEarned,
            0
          );
          const winsCount = list.filter((x) => x.isWinner).length;
          const winRate = Number(((winsCount / list.length) * 100).toFixed(1));
          return {
            model,
            avgScore,
            totalPoints,
            evaluationsCount: list.length,
            winsCount,
            winRate,
          };
        })
        .sort((a, b) => {
          if (b.totalPoints !== a.totalPoints) return b.totalPoints - a.totalPoints;
          return b.avgScore - a.avgScore;
        });

      setRankings(computed);
    } finally {
      setLoadingData(false);
    }
  }, [supabase, domainFilter, subdomainFilter, modeFilter]);

  useEffect(() => {
    if (user) {
      loadHallOfFame();
    }
  }, [user, loadHallOfFame]);

  const selectedDomainObj = KNOWLEDGE_TAXONOMY.find(
    (d) => d.id === domainFilter
  );

  const langSwitcher = (
    <div className="flex items-center gap-2">
      <label htmlFor="hofLangSelect" className="text-xs text-slate-400">
        {t.uiLangLabel}
      </label>
      <select
        id="hofLangSelect"
        value={uiLang}
        onChange={(e) => handleLangChange(e.target.value as UiLang)}
        className="rounded-lg bg-slate-900/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
      >
        <option value="fr">Français</option>
        <option value="en">English</option>
        <option value="de">Deutsch</option>
        <option value="es">Español</option>
      </select>
    </div>
  );

  if (loadingAuth) {
    return (
      <main className="relative min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <ArenaBackdrop />
        <p className="relative z-10 text-slate-400">...</p>
      </main>
    );
  }

  if (!user) {
    return (
      <main className="relative min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <ArenaBackdrop />
        <div className="relative z-10 max-w-md w-full rounded-xl border border-slate-800 bg-slate-900/90 p-6 space-y-4 text-center">
          <h1 className="text-xl font-semibold">Hall of Fame — AI Arena</h1>
          <p className="text-sm text-slate-400">
            Veuillez vous connecter sur la page d&apos;accueil pour consulter le classement.
          </p>
          <Link
            href="/"
            className="inline-block rounded-lg bg-indigo-600 hover:bg-indigo-500 px-4 py-2 text-sm font-medium"
          >
            Retour à l&apos;arène
          </Link>
        </div>
      </main>
    );
  }

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-6xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">
              Hall of Fame · Force de persuasion
            </h1>
            <p className="text-sm text-slate-400">
              Classement neutre (0–100) et points cumulés selon la qualité argumentative et les victoires.
            </p>
          </div>
          <div className="flex items-center gap-3">
            {langSwitcher}
            <Link
              href="/documentation"
              className="rounded-lg border border-slate-700 bg-slate-900/90 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-800"
            >
              {t.docLink}
            </Link>
            <Link
              href="/"
              className="rounded-lg border border-indigo-700/60 bg-indigo-950/60 px-3.5 py-1.5 text-sm text-indigo-300 hover:bg-indigo-900/60"
            >
              Retour à l&apos;arène
            </Link>
          </div>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 p-5 space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <div>
              <label className="block text-xs text-slate-400 mb-1">
                Domaine de connaissance
              </label>
              <select
                value={domainFilter}
                onChange={(e) => {
                  setDomainFilter(e.target.value);
                  setSubdomainFilter("all");
                }}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les domaines</option>
                {KNOWLEDGE_TAXONOMY.map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">
                Sous-domaine
              </label>
              <select
                value={subdomainFilter}
                onChange={(e) => setSubdomainFilter(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les sous-domaines</option>
                {(selectedDomainObj?.subdomains ?? []).map((s) => (
                  <option key={s.id} value={s.id}>
                    {s.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">Mode</label>
              <select
                value={modeFilter}
                onChange={(e) => setModeFilter(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les modes</option>
                <option value="debate">Débat</option>
                <option value="dialogue">Duel</option>
              </select>
            </div>
          </div>

          {errorMsg && (
            <p className="text-xs text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
              {errorMsg}
            </p>
          )}

          {loadingData ? (
            <p className="text-xs text-slate-400">Chargement du classement...</p>
          ) : rankings.length === 0 ? (
            <p className="text-xs text-slate-400">
              Aucune évaluation enregistrée pour ces filtres pour le moment.
            </p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs">
                <thead>
                  <tr className="border-b border-slate-800 text-slate-400">
                    <th className="py-2.5 px-3">#</th>
                    <th className="py-2.5 px-3">Modèle</th>
                    <th className="py-2.5 px-3">Points</th>
                    <th className="py-2.5 px-3">Score moyen</th>
                    <th className="py-2.5 px-3">Victoires</th>
                    <th className="py-2.5 px-3">Taux victoire</th>
                    <th className="py-2.5 px-3">Évaluations</th>
                  </tr>
                </thead>
                <tbody>
                  {rankings.map((item, index) => (
                    <tr
                      key={item.model}
                      className="border-b border-slate-800/60 hover:bg-slate-950/60"
                    >
                      <td className="py-2.5 px-3 font-semibold text-amber-300">
                        {index + 1}
                      </td>
                      <td className="py-2.5 px-3 font-mono text-emerald-300 break-all">
                        {item.model}
                      </td>
                      <td className="py-2.5 px-3 font-bold text-indigo-300">
                        {item.totalPoints.toLocaleString()} pts
                      </td>
                      <td className="py-2.5 px-3 font-semibold text-slate-100">
                        {item.avgScore.toFixed(1)} / 100
                      </td>
                      <td className="py-2.5 px-3 text-amber-300">
                        {item.winsCount}
                      </td>
                      <td className="py-2.5 px-3 text-slate-300">
                        {item.winRate.toFixed(1)}%
                      </td>
                      <td className="py-2.5 px-3 text-slate-400">
                        {item.evaluationsCount}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 p-5 space-y-4">
          <h2 className="text-base font-medium">Dernières évaluations</h2>
          {recentEvaluations.length === 0 ? (
            <p className="text-xs text-slate-400">Aucune évaluation récente.</p>
          ) : (
            <div className="space-y-3">
              {recentEvaluations.map((ev) => {
                const pts = computeArenaPoints({
                  persuasionScore: Number(ev.persuasion_score) || 0,
                  isWinner: Boolean(ev.is_winner),
                  mode: ev.mode || "debate",
                }).pointsEarned;

                return (
                  <div
                    key={ev.id}
                    className="rounded-lg border border-slate-800 bg-slate-950/90 p-3.5 text-xs space-y-1.5"
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <span className="font-mono text-emerald-300 break-all">
                        {ev.participant_model}
                      </span>
                      <div className="flex items-center gap-2">
                        <span className="font-semibold text-indigo-300">
                          +{pts} pts
                        </span>
                        <span className="font-semibold text-amber-300">
                          {Number(ev.persuasion_score).toFixed(1)} / 100
                        </span>
                        {ev.is_winner && (
                          <span className="rounded bg-amber-500/20 border border-amber-500/50 px-2 py-0.5 text-[10px] text-amber-300">
                            Meilleure persuasion
                          </span>
                        )}
                      </div>
                    </div>
                    {ev.orchestrator_model && (
                      <p className="text-[11px] text-slate-400">
                        Orchestrateur : <span className="font-mono text-slate-200">{ev.orchestrator_model}</span>
                      </p>
                    )}
                    {ev.debates?.topic && (
                      <p className="text-slate-200 font-medium">
                        {ev.debates.topic}
                      </p>
                    )}
                    <p className="text-[11px] text-indigo-300/90">
                      {getDomainLabel(ev.domain_id || "philosophy-ethics")} ·{" "}
                      {getSubdomainLabel(
                        ev.domain_id || "philosophy-ethics",
                        ev.subdomain_id || "epistemology-knowledge"
                      )}{" "}
                      · {ev.mode === "dialogue" ? "Duel" : "Débat"}
                    </p>
                    {ev.judge_rationale && (
                      <p className="text-slate-400">{ev.judge_rationale}</p>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </section>
      </div>
    </main>
  );
}
'@

Write-Utf8NoBom -RelPath "src\app\hall-of-fame\page.tsx" -Content $hofCode

# 3. Update src/app/page.tsx safely using single-quoted replacement strings
$pagePath = Join-Path $ProjectRoot "src\app\page.tsx"
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

  if ($pageRaw -notmatch "Orchestrateur\s*:") {
    $pattern1 = 'Évaluation de l&apos;orchestrateur\s*</p>'
    $replacement1 = 'Évaluation de l&apos;orchestrateur{orchestratorModelUsed ? " — " + orchestratorModelUsed : ""}</p>'
    $pageRaw = [regex]::Replace($pageRaw, $pattern1, $replacement1, 1)
  }

  if ($pageRaw -notmatch "item\.pointsEarned\s*\}\s*pts") {
    $pattern2 = '\{item\.persuasionScore\.toFixed\(1\)\}\s*/\s*100'
    $replacement2 = '{item.persuasionScore.toFixed(1)} / 100 · +{item.pointsEarned} pts'
    $pageRaw = [regex]::Replace($pageRaw, $pattern2, $replacement2)
  }

  Write-Utf8NoBom -RelPath "src\app\page.tsx" -Content $pageRaw
}

# 4. Update src/app/api/debate/route.ts safely using single-quoted strings
$routePath = Join-Path $ProjectRoot "src\app\api\debate\route.ts"
if (Test-Path $routePath) {
  $routeRaw = [System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)

  if ($routeRaw -notmatch "Bilan des points") {
    $marker = 'const evaluationSummary ='
    $idx = $routeRaw.IndexOf($marker)
    if ($idx -ge 0) {
      $lineEnd = $routeRaw.IndexOf(";", $idx)
      if ($lineEnd -gt $idx) {
        $before = $routeRaw.Substring(0, $lineEnd + 1)
        $after = $routeRaw.Substring($lineEnd + 1)
        $appendBlock = @'

evaluationSummary =
  `${evaluationSummary}\n\nOrchestrateur : ${orchestratorModelUsed}\nBilan des points : ` +
  evaluationsWithPoints
    .map(
      (e: { participantLabel: string; participantModel: string; pointsEarned: number; persuasionScore: number; isWinner: boolean }) =>
        `${e.participantLabel} (${e.participantModel}) : +${e.pointsEarned} pts (${Number(e.persuasionScore).toFixed(1)}/100${e.isWinner ? ", vainqueur" : ""})`
    )
    .join(" | ");
'@
        $routeRaw = $before + $appendBlock + $after
      }
    }
  }

  Write-Utf8NoBom -RelPath "src\app\api\debate\route.ts" -Content $routeRaw
}

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}