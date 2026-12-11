"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import { computeArenaPoints } from "@/lib/scoring";
import { KNOWLEDGE_TAXONOMY } from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";

interface EvaluationRow {
  id: string;
  domain_id: string;
  subdomain_id: string;
  mode: string;
  orchestrator_model: string | null;
  participant_model: string;
  persuasion_score: number;
  is_winner: boolean;
  created_at: string;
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
    backArena: string;
    title: string;
    subtitle: string;
    domainLabel: string;
    allDomains: string;
    subdomainLabel: string;
    allSubdomains: string;
    loadingText: string;
    emptyText: string;
    avgScoreLabel: string;
    evalsLabel: string;
    winsLabel: string;
    winRateLabel: string;
    colRank: string;
    colModel: string;
    colAvgScore: string;
    colWinRate: string;
    colEvals: string;
  }
> = {
  fr: {
    backArena: "Retour à l'arène",
    title: "Hall of Fame — Force de persuasion par domaine",
    subtitle:
      "Classement des modèles d'IA évalués uniquement sur leur force argumentative et de persuasion, indépendamment de leurs opinions.",
    domainLabel: "Domaine",
    allDomains: "Tous les domaines",
    subdomainLabel: "Sous-domaine",
    allSubdomains: "Tous les sous-domaines",
    loadingText: "Chargement du classement...",
    emptyText:
      "Aucune évaluation enregistrée pour ce filtre. Lancez un débat ou un duel sur l'arène pour alimenter le Hall of Fame.",
    avgScoreLabel: "Score moyen",
    evalsLabel: "Évaluations",
    winsLabel: "Victoires",
    winRateLabel: "Points / Taux de victoire",
    colRank: "Rang",
    colModel: "Modèle IA",
    colAvgScore: "Score moyen",
    colWinRate: "Points / Taux de victoire",
    colEvals: "Évaluations",
  },
  en: {
    backArena: "Back to arena",
    title: "Hall of Fame — Persuasion strength by domain",
    subtitle:
      "Ranking of AI models evaluated strictly on argumentative and persuasive strength, regardless of their stances.",
    domainLabel: "Domain",
    allDomains: "All domains",
    subdomainLabel: "Subdomain",
    allSubdomains: "All subdomains",
    loadingText: "Loading leaderboard...",
    emptyText:
      "No evaluations recorded for this filter yet. Launch a debate or duel in the arena to populate the Hall of Fame.",
    avgScoreLabel: "Average score",
    evalsLabel: "Evaluations",
    winsLabel: "Wins",
    winRateLabel: "Win rate",
    colRank: "Rank",
    colModel: "AI Model",
    colAvgScore: "Avg score",
    colWinRate: "Win rate",
    colEvals: "Evaluations",
  },
  de: {
    backArena: "Zurück zur Arena",
    title: "Hall of Fame — Überzeugungskraft nach Bereich",
    subtitle:
      "Rangliste der KI-Modelle, bewertet allein nach argumentativer Stärke und Überzeugungskraft, unabhängig von Standpunkten.",
    domainLabel: "Bereich",
    allDomains: "Alle Bereiche",
    subdomainLabel: "Teilbereich",
    allSubdomains: "Alle Teilbereiche",
    loadingText: "Lade Rangliste...",
    emptyText:
      "Für diesen Filter liegen noch keine Bewertungen vor. Starten Sie eine Debatte oder ein Duell in der Arena.",
    avgScoreLabel: "Durchschnitt",
    evalsLabel: "Bewertungen",
    winsLabel: "Siege",
    winRateLabel: "Siegquote",
    colRank: "Platz",
    colModel: "KI-Modell",
    colAvgScore: "Schnitt",
    colWinRate: "Siegquote",
    colEvals: "Bewertungen",
  },
  es: {
    backArena: "Volver a la arena",
    title: "Hall of Fame — Fuerza de persuasión por dominio",
    subtitle:
      "Clasificación de modelos de IA evaluados únicamente por su fuerza argumentativa y de persuasión, sin importar sus posturas.",
    domainLabel: "Dominio",
    allDomains: "Todos los dominios",
    subdomainLabel: "Subdominio",
    allSubdomains: "Todos los subdominios",
    loadingText: "Cargando clasificación...",
    emptyText:
      "Aún no hay evaluaciones para este filtro. Lanza un debate o un duelo en la arena para llenar el Hall of Fame.",
    avgScoreLabel: "Puntuación media",
    evalsLabel: "Evaluaciones",
    winsLabel: "Victorias",
    winRateLabel: "Tasa de victoria",
    colRank: "Puesto",
    colModel: "Modelo IA",
    colAvgScore: "Media",
    colWinRate: "Victorias",
    colEvals: "Evaluaciones",
  },
};

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [rows, setRows] = useState<EvaluationRow[]>([]);
  const [loading, setLoading] = useState<boolean>(true);

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }
  }, []);

  const h = HOF_LABELS[uiLang];

  const loadEvaluations = useCallback(async () => {
    setLoading(true);
    try {
      let query = supabase
        .from("debate_evaluations")
        .select(
          "id, domain_id, subdomain_id, mode, orchestrator_model, participant_model, persuasion_score, is_winner, created_at"
        )
        .order("created_at", { ascending: false })
        .limit(500);

      if (selectedDomain !== "all") {
        query = query.eq("domain_id", selectedDomain);
      }
      if (selectedSubdomain !== "all") {
        query = query.eq("subdomain_id", selectedSubdomain);
      }

      const { data } = await query;
      setRows((data as EvaluationRow[]) ?? []);
    } finally {
      setLoading(false);
    }
  }, [supabase, selectedDomain, selectedSubdomain]);

  useEffect(() => {
    loadEvaluations();
  }, [loadEvaluations]);

  const currentDomainObj = KNOWLEDGE_TAXONOMY.find(
    (d) => d.id === selectedDomain
  );

  const rankings: ModelRankingItem[] = (() => {
    const map = new Map<
      string,
      { totalScore: number; count: number; wins: number }
    >();

    for (const r of rows) {
      const key = r.participant_model || "unknown";
      const prev = map.get(key) ?? { totalScore: 0, count: 0, wins: 0 };
      prev.totalScore += Number(r.persuasion_score) || 0;
      prev.count += 1;
      if (r.is_winner) prev.wins += 1;
      map.set(key, prev);
    }

    return Array.from(map.entries())
      .map(([model, stats]) => ({
        model,
        avgScore: stats.count > 0 ? stats.totalScore / stats.count : 0,
        evaluationsCount: stats.count,
        winsCount: stats.wins,
        winRate: stats.count > 0 ? (stats.wins / stats.count) * 100 : 0,
      }))
      .sort((a, b) => {
        if (b.avgScore !== a.avgScore) return b.avgScore - a.avgScore;
        return b.winRate - a.winRate;
      });
  })();

  const topThree = rankings.slice(0, 3);

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-5xl mx-auto space-y-6">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-4">
          <Link
            href="/"
            className="text-sm text-indigo-400 hover:text-indigo-300 underline"
          >
            &larr; {h.backArena}
          </Link>
          <div className="flex items-center gap-2">
            <label htmlFor="hofLangSelect" className="text-xs text-slate-400">
              {UI_TEXT[uiLang].uiLangLabel}
            </label>
            <select
              id="hofLangSelect"
              value={uiLang}
              onChange={(e) => {
                const next = e.target.value as UiLang;
                setUiLang(next);
                localStorage.setItem("debat_ui_lang", next);
              }}
              className="rounded-lg bg-slate-900/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
            >
              <option value="fr">Français</option>
              <option value="en">English</option>
              <option value="de">Deutsch</option>
              <option value="es">Español</option>
            </select>
          </div>
        </header>

        <section className="rounded-xl border border-amber-700/40 bg-slate-900/90 backdrop-blur-sm p-6 space-y-2">
          <h1 className="text-2xl font-semibold text-amber-300">{h.title}</h1>
          <p className="text-sm text-slate-300">{h.subtitle}</p>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label
              htmlFor="hofDomainSelect"
              className="block text-xs text-slate-400 mb-1"
            >
              {h.domainLabel}
            </label>
            <select
              id="hofDomainSelect"
              value={selectedDomain}
              onChange={(e) => {
                setSelectedDomain(e.target.value);
                setSelectedSubdomain("all");
              }}
              className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-3 py-2 text-xs text-slate-100"
            >
              <option value="all">{h.allDomains}</option>
              {KNOWLEDGE_TAXONOMY.map((dom) => (
                <option key={dom.id} value={dom.id}>
                  {dom.label}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="hofSubdomainSelect"
              className="block text-xs text-slate-400 mb-1"
            >
              {h.subdomainLabel}
            </label>
            <select
              id="hofSubdomainSelect"
              value={selectedSubdomain}
              onChange={(e) => setSelectedSubdomain(e.target.value)}
              className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-3 py-2 text-xs text-slate-100"
            >
              <option value="all">{h.allSubdomains}</option>
              {(currentDomainObj?.subdomains ?? []).map((sub) => (
                <option key={sub.id} value={sub.id}>
                  {sub.label}
                </option>
              ))}
            </select>
          </div>
        </section>

        {loading ? (
          <div className="rounded-xl border border-slate-800 bg-slate-900/90 p-6 text-sm text-slate-400">
            {h.loadingText}
          </div>
        ) : rankings.length === 0 ? (
          <div className="rounded-xl border border-slate-800 bg-slate-900/90 p-6 text-sm text-slate-400">
            {h.emptyText}
          </div>
        ) : (
          <>
            <section className="grid grid-cols-1 md:grid-cols-3 gap-4">
              {topThree.map((item, idx) => (
                <div
                  key={item.model}
                  className={`rounded-xl border p-5 space-y-2 backdrop-blur-sm ${
                    idx === 0
                      ? "border-amber-500/70 bg-amber-950/25"
                      : idx === 1
                        ? "border-slate-500/60 bg-slate-900/90"
                        : "border-orange-700/60 bg-slate-900/90"
                  }`}
                >
                  <div className="flex items-center justify-between text-xs">
                    <span className="font-semibold text-amber-300">
                      #{idx + 1}
                    </span>
                    <span className="text-slate-300">
                      {h.avgScoreLabel}:{" "}
                      <strong className="text-emerald-400">
                        {item.avgScore.toFixed(1)} / 100
                      </strong>
                    </span>
                  </div>
                  <p className="text-sm font-mono text-slate-100 break-all">
                    {item.model}
                  </p>
                  <div className="flex items-center justify-between text-xs text-slate-400 pt-1">
                    <span>
                      {h.winsLabel}: {item.winsCount} ({item.winRate.toFixed(0)}%)
                    </span>
                    <span>
                      {item.evaluationsCount} {h.evalsLabel.toLowerCase()}
                    </span>
                  </div>
                </div>
              ))}
            </section>

            <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm overflow-hidden">
              <div className="overflow-x-auto">
                <table className="w-full text-left text-xs">
                  <thead className="border-b border-slate-800 bg-slate-950/80 text-slate-400 uppercase">
                    <tr>
                      <th className="py-3 px-4">{h.colRank}</th>
                      <th className="py-3 px-4">{h.colModel}</th>
                      <th className="py-3 px-4">{h.colAvgScore}</th>
                      <th className="py-3 px-4">{h.colWinRate}</th>
                      <th className="py-3 px-4">{h.colEvals}</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-800/70">
                    {rankings.map((item, idx) => (
                      <tr key={item.model} className="hover:bg-slate-800/40">
                        <td className="py-3 px-4 font-semibold text-amber-300">
                          #{idx + 1}
                        </td>
                        <td className="py-3 px-4 font-mono text-slate-100 break-all">
                          {item.model}
                        </td>
                        <td className="py-3 px-4 font-semibold text-emerald-400">
                          {item.avgScore.toFixed(2)} / 100
                        </td>
                        <td className="py-3 px-4 text-slate-300">
                          {item.winsCount} ({item.winRate.toFixed(1)}%)
                        </td>
                        <td className="py-3 px-4 text-slate-400">
                          {item.evaluationsCount}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        )}
      </div>
    </main>
  );
}