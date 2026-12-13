$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

$hofContent = @'
"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { useDbTranslations } from "@/lib/i18n-db";
import {
  KNOWLEDGE_TAXONOMY,
  getDomainLabel,
  getSubdomainLabel,
  normalizeDomainId,
  normalizeSubdomainId,
} from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";
import { ArenaHeader } from "@/components/ArenaHeader";
import { PageFooter } from "@/components/PageFooter";

interface EvaluationRow {
  id: string;
  session_id?: string | null;
  debate_id?: string | null;
  participant_index?: number | null;
  participant_model?: string | null;
  participant_label?: string | null;
  persuasion_score?: number | null;
  is_winner?: boolean | null;
  judge_rationale?: string | null;
  created_at?: string | null;
  domain?: string | null;
  subdomain?: string | null;
  domain_id?: string | null;
  subdomain_id?: string | null;
}

interface DebateMetaRow {
  id: string;
  topic?: string | null;
  domain?: string | null;
  subdomain?: string | null;
  created_at?: string | null;
}

interface EnrichedEvaluation {
  id: string;
  sessionKey: string;
  topic: string;
  model: string;
  label: string;
  score: number;
  isWinner: boolean;
  points: number;
  rationale: string;
  dateIso: string;
  domainId: string;
  subdomainId: string;
}

interface ModelRankingItem {
  model: string;
  avgScore: number;
  evaluationsCount: number;
  winsCount: number;
  winRate: number;
  totalPoints: number;
}

function formatIsoDateLocal(d: Date): string {
  const year = d.getFullYear();
  const month = String(d.getMonth() + 1).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function getDefaultDateRange(): { from: string; to: string } {
  const now = new Date();
  const firstOfPrevMonth = new Date(now.getFullYear(), now.getMonth() - 1, 1);
  return {
    from: formatIsoDateLocal(firstOfPrevMonth),
    to: formatIsoDateLocal(now),
  };
}

function toDayInput(isoStr: string): string {
  if (!isoStr) return "";
  const d = new Date(isoStr);
  if (Number.isNaN(d.getTime())) return isoStr.slice(0, 10);
  return formatIsoDateLocal(d);
}

function formatDisplayDate(isoStr: string): string {
  if (!isoStr) return "-";
  const d = new Date(isoStr);
  if (Number.isNaN(d.getTime())) return isoStr;
  return d.toLocaleDateString("fr-FR", {
    year: "numeric",
    month: "short",
    day: "2-digit",
  });
}

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [lang, setLang] = useState<string>("fr");
  const { tr: trDb } = useDbTranslations(lang);

  const trDbRef = useRef(trDb);
  trDbRef.current = trDb;

  const t = useCallback((key: string, fallback: string): string => {
    const val = trDbRef.current(key);
    return val && val.trim().length > 0 ? val : fallback;
  }, []);

  const defaultRange = useMemo(() => getDefaultDateRange(), []);

  const [items, setItems] = useState<EnrichedEvaluation[]>([]);
  const [rawDbCount, setRawDbCount] = useState<number>(0);
  const [loading, setLoading] = useState<boolean>(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const loadedOnceRef = useRef<boolean>(false);

  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [selectedModel, setSelectedModel] = useState<string>("all");
  const [winnersOnly, setWinnersOnly] = useState<boolean>(false);
  const [dateFrom, setDateFrom] = useState<string>(defaultRange.from);
  const [dateTo, setDateTo] = useState<string>(defaultRange.to);

  useEffect(() => {
    try {
      const saved =
        window.localStorage.getItem("debat_ui_lang") ||
        window.localStorage.getItem("ai_arena_lang");
      if (saved && saved.trim().length > 0) {
        setLang(saved.trim());
      }
    } catch {
      // ignorer
    }
  }, []);

  const handleLangChange = useCallback((nextLang: string) => {
    setLang(nextLang);
    try {
      window.localStorage.setItem("debat_ui_lang", nextLang);
      window.localStorage.setItem("ai_arena_lang", nextLang);
    } catch {
      // ignorer
    }
  }, []);

  const loadHallOfFame = useCallback(async () => {
    setLoading(true);
    setErrorMsg(null);
    try {
      const evalRes = await supabase
        .from("debate_evaluations")
        .select("*")
        .order("created_at", { ascending: false })
        .limit(500);

      if (evalRes.error) {
        setErrorMsg(evalRes.error.message);
        setItems([]);
        setRawDbCount(0);
        return;
      }

      const rawRows = (evalRes.data || []) as EvaluationRow[];
      setRawDbCount(rawRows.length);

      const debateById = new Map<string, DebateMetaRow>();
      const debatesRes = await supabase
        .from("debates")
        .select("id, topic, domain, subdomain, created_at")
        .limit(500);

      if (!debatesRes.error && Array.isArray(debatesRes.data)) {
        for (const d of debatesRes.data as DebateMetaRow[]) {
          if (d && d.id) debateById.set(String(d.id), d);
        }
      }

      const unknownModelLabel = t("hof.unknown_model", "Mod\u00e8le inconnu");

      const enriched: EnrichedEvaluation[] = rawRows.map((row) => {
        const linkedId = String(row.session_id || row.debate_id || "");
        const debate = linkedId ? debateById.get(linkedId) : undefined;

        const domRaw = row.domain_id || row.domain || debate?.domain || "";
        const normDom =
          normalizeDomainId(domRaw) || (domRaw ? String(domRaw) : "general");

        const subRaw = row.subdomain_id || row.subdomain || debate?.subdomain || "";
        const normSub =
          normalizeSubdomainId(normDom, subRaw) ||
          (subRaw ? String(subRaw) : "general");

        const score = Number(row.persuasion_score ?? 0);
        const won = Boolean(row.is_winner);
        const pts = Math.round(score) + (won ? 30 : 20);
        const dateIso = row.created_at || debate?.created_at || "";

        return {
          id: String(row.id),
          sessionKey: linkedId,
          topic: debate?.topic ? String(debate.topic) : "",
          model: row.participant_model
            ? String(row.participant_model)
            : unknownModelLabel,
          label: row.participant_label
            ? String(row.participant_label)
            : "Participant",
          score,
          isWinner: won,
          points: pts,
          rationale: row.judge_rationale ? String(row.judge_rationale) : "",
          dateIso,
          domainId: normDom,
          subdomainId: normSub,
        };
      });

      setItems(enriched);
    } catch (err) {
      setErrorMsg(
        err instanceof Error ? err.message : "Erreur de chargement"
      );
    } finally {
      setLoading(false);
    }
  }, [supabase, t]);

  useEffect(() => {
    if (loadedOnceRef.current) return;
    loadedOnceRef.current = true;
    void loadHallOfFame();
  }, [loadHallOfFame]);

  const subdomainOptions = useMemo(() => {
    if (selectedDomain === "all") {
      const set = new Set<string>();
      for (const it of items) {
        if (it.subdomainId) set.add(it.subdomainId);
      }
      return Array.from(set);
    }
    const domEntry = KNOWLEDGE_TAXONOMY.find((d) => d.id === selectedDomain);
    if (
      domEntry &&
      Array.isArray(domEntry.subdomains) &&
      domEntry.subdomains.length > 0
    ) {
      return domEntry.subdomains.map((s) => s.id);
    }
    const set = new Set<string>();
    for (const it of items) {
      if (it.domainId === selectedDomain && it.subdomainId) {
        set.add(it.subdomainId);
      }
    }
    return Array.from(set);
  }, [items, selectedDomain]);

  const modelOptions = useMemo(() => {
    const set = new Set<string>();
    for (const it of items) {
      if (it.model) set.add(it.model);
    }
    return Array.from(set).sort((a, b) => a.localeCompare(b));
  }, [items]);

  const filteredItems = useMemo(() => {
    return items.filter((it) => {
      if (selectedDomain !== "all" && it.domainId !== selectedDomain) return false;
      if (selectedSubdomain !== "all" && it.subdomainId !== selectedSubdomain)
        return false;
      if (selectedModel !== "all" && it.model !== selectedModel) return false;
      if (winnersOnly && !it.isWinner) return false;
      const day = toDayInput(it.dateIso);
      if (dateFrom && (!day || day < dateFrom)) return false;
      if (dateTo && (!day || day > dateTo)) return false;
      return true;
    });
  }, [
    items,
    selectedDomain,
    selectedSubdomain,
    selectedModel,
    winnersOnly,
    dateFrom,
    dateTo,
  ]);

  const ranking: ModelRankingItem[] = useMemo(() => {
    const map = new Map<
      string,
      { scoreSum: number; count: number; wins: number; points: number }
    >();
    for (const row of filteredItems) {
      const cur = map.get(row.model) || {
        scoreSum: 0,
        count: 0,
        wins: 0,
        points: 0,
      };
      cur.scoreSum += row.score;
      cur.count += 1;
      cur.wins += row.isWinner ? 1 : 0;
      cur.points += row.points;
      map.set(row.model, cur);
    }
    return Array.from(map.entries())
      .map(([model, agg]) => ({
        model,
        avgScore:
          agg.count > 0 ? Number((agg.scoreSum / agg.count).toFixed(1)) : 0,
        evaluationsCount: agg.count,
        winsCount: agg.wins,
        winRate: agg.count > 0 ? Math.round((agg.wins / agg.count) * 100) : 0,
        totalPoints: agg.points,
      }))
      .sort(
        (a, b) => b.totalPoints - a.totalPoints || b.avgScore - a.avgScore
      );
  }, [filteredItems]);

  const totalPointsPool = useMemo(
    () => filteredItems.reduce((acc, row) => acc + row.points, 0),
    [filteredItems]
  );

  const avgWinRate = useMemo(() => {
    if (filteredItems.length === 0) return 0;
    const wins = filteredItems.filter((r) => r.isWinner).length;
    return Math.round((wins / filteredItems.length) * 100);
  }, [filteredItems]);

  function resetFilters() {
    const range = getDefaultDateRange();
    setSelectedDomain("all");
    setSelectedSubdomain("all");
    setSelectedModel("all");
    setWinnersOnly(false);
    setDateFrom(range.from);
    setDateTo(range.to);
  }

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 px-4 py-8 flex flex-col justify-between">
      <ArenaBackdrop />
      <div className="relative z-10 mx-auto w-full max-w-6xl space-y-6">
        <ArenaHeader lang={lang} onLangChange={handleLangChange} />

        <header className="border-b border-slate-800 pb-4">
          <h1 className="text-2xl font-bold text-white">
            {t("hof.title", "Hall of Fame")}
          </h1>
          <p className="text-sm text-slate-300 mt-1">
            {t(
              "hof.subtitle",
              "Dashboard des points, crit\u00e8res par th\u00e8me / sous-th\u00e8me et date, et historique des \u00e9valuations."
            )}
          </p>
        </header>

        <section className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="rounded-2xl border border-slate-800 bg-slate-900/90 p-4">
            <p className="text-xs uppercase tracking-wider text-slate-400">
              {t("hof.kpi_total_points", "Total points")}
            </p>
            <p className="mt-1 text-2xl font-bold text-indigo-300">
              {totalPointsPool.toLocaleString()} pts
            </p>
          </div>
          <div className="rounded-2xl border border-slate-800 bg-slate-900/90 p-4">
            <p className="text-xs uppercase tracking-wider text-slate-400">
              {t("hof.kpi_leader", "Mod\u00e8le en t\u00eate")}
            </p>
            <p className="mt-1 truncate font-mono text-base font-semibold text-amber-300">
              {ranking[0]?.model || "-"}
            </p>
          </div>
          <div className="rounded-2xl border border-slate-800 bg-slate-900/90 p-4">
            <p className="text-xs uppercase tracking-wider text-slate-400">
              {t("hof.kpi_evaluations", "\u00c9valuations filtr\u00e9es")}
            </p>
            <p className="mt-1 text-2xl font-bold text-emerald-300">
              {filteredItems.length}
            </p>
          </div>
          <div className="rounded-2xl border border-slate-800 bg-slate-900/90 p-4">
            <p className="text-xs uppercase tracking-wider text-slate-400">
              {t("hof.kpi_win_rate", "Taux de victoire")}
            </p>
            <p className="mt-1 text-2xl font-bold text-slate-100">
              {avgWinRate}%
            </p>
          </div>
        </section>

        <section className="rounded-2xl border border-slate-800 bg-slate-900/90 p-4 space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h2 className="text-sm font-semibold uppercase tracking-wider text-slate-300">
              {t("hof.filters_title", "Crit\u00e8res d'analyse")}
            </h2>
            <button
              type="button"
              onClick={resetFilters}
              className="rounded-lg border border-slate-700 bg-slate-950/80 px-3 py-1 text-xs text-slate-300 hover:bg-slate-800 cursor-pointer"
            >
              {t("hof.reset_filters", "R\u00e9initialiser")}
            </button>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-3 text-xs">
            <div>
              <label htmlFor="hofDomainSelect" className="block text-slate-400 mb-1">
                {t("hof.filter_domain", "Th\u00e8me")}
              </label>
              <select
                id="hofDomainSelect"
                value={selectedDomain}
                onChange={(e) => {
                  setSelectedDomain(e.target.value);
                  setSelectedSubdomain("all");
                }}
                className="w-full rounded-lg border border-slate-700 bg-slate-950 px-2.5 py-2 text-slate-100"
              >
                <option value="all">{t("hof.all_domains", "Tous les th\u00e8mes")}</option>
                {KNOWLEDGE_TAXONOMY.map((dom) => (
                  <option key={dom.id} value={dom.id}>
                    {dom.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label htmlFor="hofSubdomainSelect" className="block text-slate-400 mb-1">
                {t("hof.filter_subdomain", "Sous-th\u00e8me")}
              </label>
              <select
                id="hofSubdomainSelect"
                value={selectedSubdomain}
                onChange={(e) => setSelectedSubdomain(e.target.value)}
                className="w-full rounded-lg border border-slate-700 bg-slate-950 px-2.5 py-2 text-slate-100"
              >
                <option value="all">{t("hof.all_subdomains", "Tous les sous-th\u00e8mes")}</option>
                {subdomainOptions.map((subId) => (
                  <option key={subId} value={subId}>
                    {selectedDomain !== "all"
                      ? getSubdomainLabel(selectedDomain, subId) || subId
                      : subId}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label htmlFor="hofModelSelect" className="block text-slate-400 mb-1">
                {t("hof.filter_model", "Mod\u00e8le")}
              </label>
              <select
                id="hofModelSelect"
                value={selectedModel}
                onChange={(e) => setSelectedModel(e.target.value)}
                className="w-full rounded-lg border border-slate-700 bg-slate-950 px-2.5 py-2 text-slate-100"
              >
                <option value="all">{t("hof.all_models", "Tous les mod\u00e8les")}</option>
                {modelOptions.map((m) => (
                  <option key={m} value={m}>
                    {m}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label htmlFor="hofDateFrom" className="block text-slate-400 mb-1">
                {t("hof.date_from", "Date d\u00e9but")}
              </label>
              <input
                id="hofDateFrom"
                type="date"
                value={dateFrom}
                onChange={(e) => setDateFrom(e.target.value)}
                className="w-full rounded-lg border border-slate-700 bg-slate-950 px-2.5 py-1.5 text-slate-100"
              />
            </div>

            <div>
              <label htmlFor="hofDateTo" className="block text-slate-400 mb-1">
                {t("hof.date_to", "Date fin")}
              </label>
              <input
                id="hofDateTo"
                type="date"
                value={dateTo}
                onChange={(e) => setDateTo(e.target.value)}
                className="w-full rounded-lg border border-slate-700 bg-slate-950 px-2.5 py-1.5 text-slate-100"
              />
            </div>
          </div>

          <div className="flex items-center gap-2 pt-1">
            <input
              id="hofWinnersOnly"
              type="checkbox"
              checked={winnersOnly}
              onChange={(e) => setWinnersOnly(e.target.checked)}
              className="h-4 w-4 rounded border-slate-700 bg-slate-950 text-indigo-600"
            />
            <label htmlFor="hofWinnersOnly" className="text-xs text-slate-300 cursor-pointer">
              {t("hof.winners_only", "Afficher uniquement les vainqueurs")}
            </label>
          </div>
        </section>

        {errorMsg && (
          <div className="rounded-xl border border-rose-500/40 bg-rose-950/50 p-4 text-sm text-rose-200">
            {errorMsg}
          </div>
        )}

        {loading ? (
          <p className="text-sm text-slate-300">
            {t("hall_of_fame.chargement", "Chargement...")}
          </p>
        ) : (
          <>
            <section className="rounded-2xl border border-slate-800 bg-slate-900/90 p-5">
              <h2 className="mb-4 text-lg font-semibold text-amber-300">
                {t("hof.ranking_title", "Classement g\u00e9n\u00e9ral par points")}
              </h2>

              {ranking.length === 0 ? (
                <p className="text-sm text-slate-300">
                  {rawDbCount === 0
                    ? t(
                        "hof.empty_db",
                        "Aucun score n'est encore enregistr\u00e9 en base (table debate_evaluations vide)."
                      )
                    : t(
                        "hof.empty_filtered",
                        "Aucune \u00e9valuation ne correspond aux crit\u00e8res s\u00e9lectionn\u00e9s."
                      )}
                </p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-left text-sm">
                    <thead>
                      <tr className="border-b border-slate-800 text-xs uppercase text-slate-400">
                        <th className="py-2.5 pr-4">#</th>
                        <th className="py-2.5 pr-4">{t("hall_of_fame.modele", "Mod\u00e8le")}</th>
                        <th className="py-2.5 pr-4">{t("hall_of_fame.points", "Points")}</th>
                        <th className="py-2.5 pr-4">{t("hall_of_fame.score_moyen", "Score moyen")}</th>
                        <th className="py-2.5 pr-4">{t("hall_of_fame.victoires", "Victoires")}</th>
                        <th className="py-2.5 pr-4">{t("hall_of_fame.taux_victoire", "Taux de victoire")}</th>
                        <th className="py-2.5">{t("hall_of_fame.evaluations", "\u00c9valuations")}</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-slate-800/80">
                      {ranking.map((item, idx) => (
                        <tr key={item.model} className="hover:bg-slate-800/30">
                          <td className="py-2.5 pr-4 font-semibold text-amber-300">{idx + 1}</td>
                          <td className="py-2.5 pr-4 font-mono text-xs text-slate-100">{item.model}</td>
                          <td className="py-2.5 pr-4 font-semibold text-indigo-300">{item.totalPoints} pts</td>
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

            <section className="rounded-2xl border border-slate-800 bg-slate-900/90 p-5 space-y-3">
              <h2 className="text-lg font-semibold text-emerald-300">
                {t("hof.recent_title", "Derni\u00e8res \u00e9valuations")} ({filteredItems.length})
              </h2>

              {filteredItems.length === 0 ? (
                <p className="text-sm text-slate-300">
                  {rawDbCount === 0
                    ? t(
                        "hof.empty_db",
                        "Aucun score n'est encore enregistr\u00e9 en base (table debate_evaluations vide)."
                      )
                    : t(
                        "hof.empty_filtered",
                        "Aucune \u00e9valuation ne correspond aux crit\u00e8res s\u00e9lectionn\u00e9s."
                      )}
                </p>
              ) : (
                <div className="space-y-2">
                  {filteredItems.slice(0, 40).map((ev) => {
                    const domLabel = ev.domainId ? getDomainLabel(ev.domainId) : "";
                    const subLabel = ev.domainId
                      ? getSubdomainLabel(ev.domainId, ev.subdomainId)
                      : "";
                    return (
                      <div
                        key={ev.id}
                        className="rounded-xl border border-slate-800 bg-slate-950/80 p-3 text-xs space-y-1.5"
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex flex-wrap items-center gap-2">
                            <strong className="text-white">{ev.label}</strong>
                            <span className="font-mono text-emerald-300">({ev.model})</span>
                            {(domLabel || subLabel) && (
                              <span className="rounded bg-indigo-950/70 border border-indigo-700/50 px-2 py-0.5 text-[11px] text-indigo-200">
                                {domLabel || ev.domainId}
                                {subLabel
                                  ? ` · ${subLabel}`
                                  : ev.subdomainId
                                    ? ` · ${ev.subdomainId}`
                                    : ""}
                              </span>
                            )}
                          </div>
                          <div className="flex items-center gap-3">
                            <span className="text-slate-400">{formatDisplayDate(ev.dateIso)}</span>
                            <span className="font-semibold text-indigo-300">+{ev.points} pts</span>
                            <span className="text-amber-300">{ev.score.toFixed(1)}/100</span>
                            {ev.isWinner && (
                              <span className="rounded bg-emerald-500/20 px-2 py-0.5 text-emerald-300 font-semibold">
                                {t("hof.winner", "Vainqueur")}
                              </span>
                            )}
                          </div>
                        </div>
                        {ev.topic && (
                          <p className="text-slate-300 font-medium line-clamp-1">{ev.topic}</p>
                        )}
                        {ev.rationale && <p className="text-slate-400">{ev.rationale}</p>}
                      </div>
                    );
                  })}
                </div>
              )}
            </section>
          </>
        )}
      </div>
      <PageFooter pageKey="hall-of-fame" lang={lang} />
    </main>
  );
}
'@ -replace "`r`n", "`n"

[System.IO.File]::WriteAllText($hofPath, $hofContent.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/hall-of-fame/page.tsx mis a jour (400 corrige + dates par defaut du 1er du mois precedent a aujourd'hui)." -ForegroundColor Green

# Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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
foreach ($key in $pages.Keys) {
  $p = $pages[$key]
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $line = '  "' + $key + '": "' + (Format-BerlinDateTime $lw) + '",'
    $tsLines += $line
  } else {
    $line = '  "' + $key + '": "",'
    $tsLines += $line
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green