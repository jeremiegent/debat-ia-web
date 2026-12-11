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

const HOF_LABELS: Record<
  UiLang,
  {
    pageTitle: string;
    pageSubtitle: string;
    backToArena: string;
    domainLabel: string;
    allDomains: string;
    subdomainLabel: string;
    allSubdomains: string;
    modeLabel: string;
    allModes: string;
    modeDebate: string;
    modeDialogue: string;
    loadingText: string;
    emptyRanking: string;
    colModel: string;
    colPoints: string;
    colAvgScore: string;
    colWins: string;
    colWinRate: string;
    colEvaluations: string;
    recentTitle: string;
    emptyRecent: string;
    winnerBadge: string;
    orchestratorPrefix: string;
    loginRequiredTitle: string;
    loginRequiredDesc: string;
  }
> = {
  fr: {
    pageTitle: "Hall of Fame Â· Force de persuasion",
    pageSubtitle:
      "Classement neutre (0â€“100) et points cumulÃ©s selon la qualitÃ© argumentative et les victoires.",
    backToArena: "Retour Ã  l'arÃ¨ne",
    domainLabel: "Domaine de connaissance",
    allDomains: "Tous les domaines",
    subdomainLabel: "Sous-domaine",
    allSubdomains: "Tous les sous-domaines",
    modeLabel: "Mode",
    allModes: "Tous les modes",
    modeDebate: "DÃ©bat",
    modeDialogue: "Duel",
    loadingText: "Chargement du classement...",
    emptyRanking:
      "Aucune Ã©valuation enregistrÃ©e pour ces filtres pour le moment.",
    colModel: "ModÃ¨le",
    colPoints: "Points",
    colAvgScore: "Score moyen",
    colWins: "Victoires",
    colWinRate: "Taux victoire",
    colEvaluations: "Ã‰valuations",
    recentTitle: "DerniÃ¨res Ã©valuations",
    emptyRecent: "Aucune Ã©valuation rÃ©cente.",
    winnerBadge: "Meilleure persuasion",
    orchestratorPrefix: "Orchestrateur",
    loginRequiredTitle: "Hall of Fame â€” AI Arena",
    loginRequiredDesc:
      "Veuillez vous connecter sur la page d'accueil pour consulter le classement.",
  },
  en: {
    pageTitle: "Hall of Fame Â· Persuasion Power",
    pageSubtitle:
      "Neutral ranking (0â€“100) and cumulative points based on argument quality and wins.",
    backToArena: "Back to arena",
    domainLabel: "Knowledge domain",
    allDomains: "All domains",
    subdomainLabel: "Subdomain",
    allSubdomains: "All subdomains",
    modeLabel: "Mode",
    allModes: "All modes",
    modeDebate: "Debate",
    modeDialogue: "Duel",
    loadingText: "Loading leaderboard...",
    emptyRanking: "No evaluations recorded for these filters yet.",
    colModel: "Model",
    colPoints: "Points",
    colAvgScore: "Avg score",
    colWins: "Wins",
    colWinRate: "Win rate",
    colEvaluations: "Evaluations",
    recentTitle: "Recent evaluations",
    emptyRecent: "No recent evaluations.",
    winnerBadge: "Top persuasion",
    orchestratorPrefix: "Orchestrator",
    loginRequiredTitle: "Hall of Fame â€” AI Arena",
    loginRequiredDesc:
      "Please sign in on the home page to view the leaderboard.",
  },
  de: {
    pageTitle: "Hall of Fame Â· Ãœberzeugungskraft",
    pageSubtitle:
      "Neutrale Rangliste (0â€“100) und Gesamtpunkte nach ArgumentationsstÃ¤rke und Siegen.",
    backToArena: "ZurÃ¼ck zur Arena",
    domainLabel: "Wissensbereich",
    allDomains: "Alle Bereiche",
    subdomainLabel: "Unterbereich",
    allSubdomains: "Alle Unterbereiche",
    modeLabel: "Modus",
    allModes: "Alle Modi",
    modeDebate: "Debatte",
    modeDialogue: "Duell",
    loadingText: "Rangliste wird geladen...",
    emptyRanking:
      "FÃ¼r diese Filter liegen noch keine Bewertungen vor.",
    colModel: "Modell",
    colPoints: "Punkte",
    colAvgScore: "Durchschnitt",
    colWins: "Siege",
    colWinRate: "Siegquote",
    colEvaluations: "Bewertungen",
    recentTitle: "Aktuelle Bewertungen",
    emptyRecent: "Keine aktuellen Bewertungen.",
    winnerBadge: "Beste Ãœberzeugung",
    orchestratorPrefix: "Orchestrator",
    loginRequiredTitle: "Hall of Fame â€” AI Arena",
    loginRequiredDesc:
      "Bitte melde dich auf der Startseite an, um die Rangliste zu sehen.",
  },
  es: {
    pageTitle: "Hall of Fame Â· Poder de persuasiÃ³n",
    pageSubtitle:
      "ClasificaciÃ³n neutral (0â€“100) y puntos acumulados segÃºn la argumentaciÃ³n y las victorias.",
    backToArena: "Volver a la arena",
    domainLabel: "Dominio de conocimiento",
    allDomains: "Todos los dominios",
    subdomainLabel: "Subdominio",
    allSubdomains: "Todos los subdominios",
    modeLabel: "Modo",
    allModes: "Todos los modos",
    modeDebate: "Debate",
    modeDialogue: "Duelo",
    loadingText: "Cargando clasificaciÃ³n...",
    emptyRanking:
      "AÃºn no hay evaluaciones registradas para estos filtros.",
    colModel: "Modelo",
    colPoints: "Puntos",
    colAvgScore: "Promedio",
    colWins: "Victorias",
    colWinRate: "% Victoria",
    colEvaluations: "Evaluaciones",
    recentTitle: "Evaluaciones recientes",
    emptyRecent: "Sin evaluaciones recientes.",
    winnerBadge: "Mejor persuasiÃ³n",
    orchestratorPrefix: "Orquestador",
    loginRequiredTitle: "Hall of Fame â€” AI Arena",
    loginRequiredDesc:
      "Inicia sesiÃ³n en la pÃ¡gina principal para consultar la clasificaciÃ³n.",
  },
};

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const t = UI_TEXT[uiLang];
  const hof = HOF_LABELS[uiLang] ?? HOF_LABELS.fr;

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
      let rawRows: EvaluationRow[] = [];

      const firstAttempt = await supabase
        .from("debate_evaluations")
        .select("*")
        .limit(300);

      if (firstAttempt.error) {
        setErrorMsg(firstAttempt.error.message);
        setRankings([]);
        setRecentEvaluations([]);
        return;
      }

      rawRows = Array.isArray(firstAttempt.data)
        ? (firstAttempt.data as unknown as EvaluationRow[])
        : [];

      const debateIds = Array.from(
        new Set(
          rawRows
            .map((r) => r.debate_id)
            .filter((id): id is string => typeof id === "string" && id.length > 0)
        )
      );

      const debateMap = new Map<
        string,
        { topic?: string | null; domain?: string | null; subdomain?: string | null; mode?: string | null }
      >();

      if (debateIds.length > 0) {
        const debatesRes = await supabase
          .from("debates")
          .select("*")
          .in("id", debateIds);

        if (!debatesRes.error && Array.isArray(debatesRes.data)) {
          for (const d of debatesRes.data as Array<Record<string, unknown>>) {
            if (typeof d.id === "string") {
              debateMap.set(d.id, {
                topic: typeof d.topic === "string" ? d.topic : null,
                domain:
                  typeof d.domain === "string"
                    ? d.domain
                    : typeof d.domain_id === "string"
                    ? d.domain_id
                    : null,
                subdomain:
                  typeof d.subdomain === "string"
                    ? d.subdomain
                    : typeof d.subdomain_id === "string"
                    ? d.subdomain_id
                    : null,
                mode: typeof d.mode === "string" ? d.mode : null,
              });
            }
          }
        }
      }

      const enrichedRows = rawRows.map((r) => {
        const linkedDebate = r.debate_id ? debateMap.get(r.debate_id) : undefined;
        const topicStr = linkedDebate?.topic || r.debates?.topic || "";
        const heuristic = inferTaxonomyFromTopicHeuristic(topicStr);
        const domId = normalizeDomainId(
          r.domain_id ||
            linkedDebate?.domain ||
            r.debates?.domain_id ||
            r.debates?.domain ||
            heuristic.domainId
        );
        const subId = normalizeSubdomainId(
          domId,
          r.subdomain_id ||
            linkedDebate?.subdomain ||
            r.debates?.subdomain_id ||
            r.debates?.subdomain ||
            heuristic.subdomainId
        );
        const resolvedMode =
          r.mode || linkedDebate?.mode || r.debates?.mode || "debate";

        return {
          ...r,
          domain_id: domId,
          subdomain_id: subId,
          mode: resolvedMode,
          debates: {
            topic: topicStr || null,
            domain: linkedDebate?.domain ?? r.debates?.domain ?? null,
            subdomain: linkedDebate?.subdomain ?? r.debates?.subdomain ?? null,
            mode: resolvedMode,
          },
        };
      });

      enrichedRows.sort((a, b) => {
        const ta = a.created_at ? Date.parse(a.created_at) : 0;
        const tb = b.created_at ? Date.parse(b.created_at) : 0;
        return tb - ta;
      });

      const filteredRows = enrichedRows.filter((r) => {
        if (domainFilter !== "all" && r.domain_id !== domainFilter) return false;
        if (subdomainFilter !== "all" && r.subdomain_id !== subdomainFilter) {
          return false;
        }
        if (modeFilter !== "all" && r.mode !== modeFilter) return false;
        return true;
      });

      setRecentEvaluations(filteredRows.slice(0, 40));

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
        <option value="fr">FranÃ§ais</option>
        <option value="en">English</option>
        <option value="de">Deutsch</option>
        <option value="es">EspaÃ±ol</option>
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
          <h1 className="text-xl font-semibold">{hof.loginRequiredTitle}</h1>
          <p className="text-sm text-slate-400">{hof.loginRequiredDesc}</p>
          <Link
            href="/"
            className="inline-block rounded-lg bg-indigo-600 hover:bg-indigo-500 px-4 py-2 text-sm font-medium"
          >
            {hof.backToArena}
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
            <h1 className="text-2xl font-semibold">{hof.pageTitle}</h1>
            <p className="text-sm text-slate-400">{hof.pageSubtitle}</p>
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
              {hof.backToArena}
            </Link>
          </div>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 p-5 space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <div>
              <label className="block text-xs text-slate-400 mb-1">
                {hof.domainLabel}
              </label>
              <select
                value={domainFilter}
                onChange={(e) => {
                  setDomainFilter(e.target.value);
                  setSubdomainFilter("all");
                }}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
              >
                <option value="all">{hof.allDomains}</option>
                {KNOWLEDGE_TAXONOMY.map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">
                {hof.subdomainLabel}
              </label>
              <select
                value={subdomainFilter}
                onChange={(e) => setSubdomainFilter(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
              >
                <option value="all">{hof.allSubdomains}</option>
                {(selectedDomainObj?.subdomains ?? []).map((s) => (
                  <option key={s.id} value={s.id}>
                    {s.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">
                {hof.modeLabel}
              </label>
              <select
                value={modeFilter}
                onChange={(e) => setModeFilter(e.target.value)}
                className="w-full rounded-lg bg-slate-950 border border-slate-800 px-3 py-2 text-xs text-slate-100"
              >
                <option value="all">{hof.allModes}</option>
                <option value="debate">{hof.modeDebate}</option>
                <option value="dialogue">{hof.modeDialogue}</option>
              </select>
            </div>
          </div>

          {errorMsg && (
            <p className="text-xs text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
              {errorMsg}
            </p>
          )}

          {loadingData ? (
            <p className="text-xs text-slate-400">{hof.loadingText}</p>
          ) : rankings.length === 0 ? (
            <p className="text-xs text-slate-400">{hof.emptyRanking}</p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs">
                <thead>
                  <tr className="border-b border-slate-800 text-slate-400">
                    <th className="py-2.5 px-3">#</th>
                    <th className="py-2.5 px-3">{hof.colModel}</th>
                    <th className="py-2.5 px-3">{hof.colPoints}</th>
                    <th className="py-2.5 px-3">{hof.colAvgScore}</th>
                    <th className="py-2.5 px-3">{hof.colWins}</th>
                    <th className="py-2.5 px-3">{hof.colWinRate}</th>
                    <th className="py-2.5 px-3">{hof.colEvaluations}</th>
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
          <h2 className="text-base font-medium">{hof.recentTitle}</h2>
          {recentEvaluations.length === 0 ? (
            <p className="text-xs text-slate-400">{hof.emptyRecent}</p>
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
                            {hof.winnerBadge}
                          </span>
                        )}
                      </div>
                    </div>
                    {ev.orchestrator_model && (
                      <p className="text-[11px] text-slate-400">
                        {hof.orchestratorPrefix} :{" "}
                        <span className="font-mono text-slate-200">
                          {ev.orchestrator_model}
                        </span>
                      </p>
                    )}
                    {ev.debates?.topic && (
                      <p className="text-slate-200 font-medium">
                        {ev.debates.topic}
                      </p>
                    )}
                    <p className="text-[11px] text-indigo-300/90">
                      {getDomainLabel(ev.domain_id || "philosophy-ethics")} Â·{" "}
                      {getSubdomainLabel(
                        ev.domain_id || "philosophy-ethics",
                        ev.subdomain_id || "epistemology-knowledge"
                      )}{" "}
                      Â·{" "}
                      {ev.mode === "dialogue" ? hof.modeDialogue : hof.modeDebate}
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