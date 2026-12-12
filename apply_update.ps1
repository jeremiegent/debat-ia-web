$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$targetFile = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$hofContent = @'
"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";

export const HOF_PAGE_UPDATED = "2026-12-12 18:04 CET";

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

const DEFAULT_LABELS: Record<UiLang, Record<string, string>> = {
  fr: {
    "hof.title": "Hall of Fame",
    "hof.subtitle": "Classement des modèles, points accumulés et historique des évaluations.",
    "hof.back_arena": "Retour à l'arène",
    "hof.ranking_title": "Classement général par points",
    "hof.empty": "Aucune évaluation enregistrée pour le moment.",
    "hof.recent_title": "Dernières évaluations",
    "hof.unknown_model": "Modèle inconnu",
    "hof.winner": "Vainqueur",
  },
  en: {
    "hof.title": "Hall of Fame",
    "hof.subtitle": "Model rankings, accumulated points, and evaluation history.",
    "hof.back_arena": "Back to arena",
    "hof.ranking_title": "Overall points leaderboard",
    "hof.empty": "No evaluations recorded yet.",
    "hof.recent_title": "Recent evaluations",
    "hof.unknown_model": "Unknown model",
    "hof.winner": "Winner",
  },
  de: {
    "hof.title": "Hall of Fame",
    "hof.subtitle": "Modell-Rangliste, gesammelte Punkte und Bewertungshistorie.",
    "hof.back_arena": "Zurück zur Arena",
    "hof.ranking_title": "Gesamtwertung nach Punkten",
    "hof.empty": "Noch keine Bewertungen vorhanden.",
    "hof.recent_title": "Aktuelle Bewertungen",
    "hof.unknown_model": "Unbekanntes Modell",
    "hof.winner": "Gewinner",
  },
  es: {
    "hof.title": "Hall of Fame",
    "hof.subtitle": "Clasificación de modelos, puntos acumulados e historial de evaluaciones.",
    "hof.back_arena": "Volver a la arena",
    "hof.ranking_title": "Clasificación general por puntos",
    "hof.empty": "Aún no hay evaluaciones registradas.",
    "hof.recent_title": "Últimas evaluaciones",
    "hof.unknown_model": "Modelo desconocido",
    "hof.winner": "Ganador",
  },
};

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [lang, setLang] = useState<UiLang>("fr");
  const [dbLabels, setDbLabels] = useState<Record<string, string>>({});
  const [evaluations, setEvaluations] = useState<EvaluationRow[]>([]);
  const [ranking, setRanking] = useState<ModelRankingItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const tr = useMemo(() => {
    const fallback = DEFAULT_LABELS[lang] || DEFAULT_LABELS.fr;
    return (key: string): string => dbLabels[key] || fallback[key] || key;
  }, [dbLabels, lang]);

  useEffect(() => {
    try {
      const saved =
        (window.localStorage.getItem("debat_ui_lang") as UiLang | null) ||
        (window.localStorage.getItem("ai_arena_lang") as UiLang | null);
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
      window.localStorage.setItem("debat_ui_lang", nextLang);
      window.localStorage.setItem("ai_arena_lang", nextLang);
    } catch {
      // ignorer
    }
  };

  const loadTranslations = useCallback(
    async (activeLang: UiLang) => {
      try {
        const { data, error } = await supabase
          .from("ui_translations")
          .select("translation_key, translation_value")
          .eq("lang", activeLang);

        if (!error && Array.isArray(data)) {
          const map: Record<string, string> = {};
          for (const row of data) {
            if (row.translation_key && typeof row.translation_value === "string") {
              map[row.translation_key] = row.translation_value;
            }
          }
          setDbLabels(map);
        }
      } catch {
        // repli automatique sur DEFAULT_LABELS
      }
    },
    [supabase]
  );

  useEffect(() => {
    void loadTranslations(lang);
  }, [lang, loadTranslations]);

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

      const unknownLabel = tr("hof.unknown_model");
      const map = new Map<
        string,
        { scoreSum: number; count: number; wins: number; points: number }
      >();

      for (const row of rows) {
        const modelName = row.participant_model || unknownLabel;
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
  }, [supabase, tr]);

  useEffect(() => {
    void loadHallOfFame();
  }, [loadHallOfFame]);

  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 px-4 py-8">
      <div className="mx-auto max-w-6xl space-y-6">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-4">
          <div>
            <h1 className="text-2xl font-bold text-white">{tr("hof.title")}</h1>
            <p className="text-sm text-slate-400">{tr("hof.subtitle")}</p>
            <p className="mt-1 font-mono text-xs text-slate-500">
              Mise à jour : 2026-12-12 18:04 CET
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
              {tr("hof.back_arena")}
            </Link>
          </div>
        </header>

        {errorMsg && (
          <div className="rounded-xl border border-rose-500/40 bg-rose-950/50 p-4 text-sm text-rose-200">
            {errorMsg}
          </div>
        )}

        {loading ? (
          <p className="text-sm text-slate-400">Chargement...</p>
        ) : (
          <>
            <section className="rounded-2xl border border-slate-800 bg-slate-900/70 p-5">
              <h2 className="mb-4 text-lg font-semibold text-amber-300">
                {tr("hof.ranking_title")}
              </h2>

              {ranking.length === 0 ? (
                <p className="text-sm text-slate-400">{tr("hof.empty")}</p>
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
                {tr("hof.recent_title")} ({evaluations.length})
              </h2>

              {evaluations.length === 0 ? (
                <p className="text-sm text-slate-400">{tr("hof.empty")}</p>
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
                              ({ev.participant_model || tr("hof.unknown_model")})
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
                                {tr("hof.winner")}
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

$parentDir = Split-Path -Parent $targetFile
if (-not (Test-Path $parentDir)) {
  New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
}

[System.IO.File]::WriteAllText($targetFile, $hofContent, $utf8NoBom)
Write-Host "Ecrit en UTF-8 sans BOM : $targetFile" -ForegroundColor Green