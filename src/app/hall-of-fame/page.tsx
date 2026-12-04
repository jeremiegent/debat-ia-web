"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import {
  KNOWLEDGE_TAXONOMY,
  getDomainLabel,
  getSubdomainLabel,
} from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";

interface EvaluationRow {
  id: string;
  debate_id: string;
  domain_id: string;
  subdomain_id: string;
  mode: "debate" | "dialogue";
  orchestrator_model: string;
  participant_model: string;
  participant_label: string;
  persuasion_score: number;
  is_winner: boolean;
  judge_rationale: string | null;
  created_at: string;
}

interface ModelLeaderboardStats {
  model: string;
  participations: number;
  wins: number;
  losses: number;
  winRate: number;
  avgScore: number;
  representativeScore: number;
  topDomain: string;
}

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());

  const [loading, setLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [evaluations, setEvaluations] = useState<EvaluationRow[]>([]);

  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [selectedMode, setSelectedMode] = useState<string>("all");
  const [selectedOrchestrator, setSelectedOrchestrator] = useState<string>("all");

  const [modelA, setModelA] = useState<string>("");
  const [modelB, setModelB] = useState<string>("");

  const availableSubdomains = useMemo(() => {
    if (selectedDomain === "all") {
      return KNOWLEDGE_TAXONOMY.flatMap((d) => d.subdomains);
    }
    return (
      KNOWLEDGE_TAXONOMY.find((d) => d.id === selectedDomain)?.subdomains ?? []
    );
  }, [selectedDomain]);

  const loadEvaluations = useCallback(async () => {
    setLoading(true);
    setErrorMsg(null);
    try {
      const { data: sessionData } = await supabase.auth.getSession();
      const accessToken = sessionData.session?.access_token;
      if (!accessToken) {
        setErrorMsg("Session expir\u00e9e ou non authentifi\u00e9e.");
        setLoading(false);
        return;
      }

      const params = new URLSearchParams();
      if (selectedDomain !== "all") params.set("domainId", selectedDomain);
      if (selectedSubdomain !== "all") params.set("subdomainId", selectedSubdomain);
      if (selectedMode !== "all") params.set("mode", selectedMode);
      if (selectedOrchestrator !== "all") {
        params.set("orchestrator", selectedOrchestrator);
      }

      const res = await fetch(`/api/evaluations?${params.toString()}`, {
        headers: { Authorization: `Bearer ${accessToken}` },
        cache: "no-store",
      });
      const json = await res.json();
      if (!res.ok) {
        setErrorMsg(json.error || "Impossible de charger le Hall of Fame.");
        setLoading(false);
        return;
      }

      const rows: EvaluationRow[] = Array.isArray(json.evaluations)
        ? json.evaluations.map((r: EvaluationRow) => ({
            ...r,
            persuasion_score: Number(r.persuasion_score) || 0,
          }))
        : [];
      setEvaluations(rows);

      const distinctModels = Array.from(
        new Set(rows.map((r) => r.participant_model).filter(Boolean))
      );
      if (distinctModels.length > 0) {
        setModelA((prev) =>
          prev && distinctModels.includes(prev) ? prev : distinctModels[0]
        );
        setModelB((prev) =>
          prev && distinctModels.includes(prev)
            ? prev
            : distinctModels[1] || distinctModels[0]
        );
      }
    } catch (err: unknown) {
      setErrorMsg(err instanceof Error ? err.message : "Erreur r\u00e9seau.");
    } finally {
      setLoading(false);
    }
  }, [
    supabase,
    selectedDomain,
    selectedSubdomain,
    selectedMode,
    selectedOrchestrator,
  ]);

  useEffect(() => {
    loadEvaluations();
  }, [loadEvaluations]);

  const orchestratorOptions = useMemo(() => {
    return Array.from(
      new Set(evaluations.map((e) => e.orchestrator_model).filter(Boolean))
    );
  }, [evaluations]);

  const leaderboard = useMemo<ModelLeaderboardStats[]>(() => {
    const grouped = new Map<
      string,
      {
        scores: number[];
        wins: number;
        domainCounts: Map<string, number>;
      }
    >();

    for (const row of evaluations) {
      const m = row.participant_model || "inconnu";
      const cur = grouped.get(m) ?? {
        scores: [],
        wins: 0,
        domainCounts: new Map<string, number>(),
      };
      cur.scores.push(row.persuasion_score);
      if (row.is_winner) cur.wins += 1;
      cur.domainCounts.set(
        row.domain_id,
        (cur.domainCounts.get(row.domain_id) ?? 0) + 1
      );
      grouped.set(m, cur);
    }

    const priorMean = 65;
    const priorWeight = 3;

    const list: ModelLeaderboardStats[] = Array.from(grouped.entries()).map(
      ([model, info]) => {
        const participations = info.scores.length;
        const wins = info.wins;
        const losses = Math.max(0, participations - wins);
        const sum = info.scores.reduce((a, b) => a + b, 0);
        const avgScore = participations > 0 ? sum / participations : 0;
        const representativeScore =
          (sum + priorWeight * priorMean) / (participations + priorWeight);
        const winRate = participations > 0 ? (wins / participations) * 100 : 0;

        let topDomId = "";
        let topDomCount = 0;
        for (const [dId, cnt] of info.domainCounts.entries()) {
          if (cnt > topDomCount) {
            topDomCount = cnt;
            topDomId = dId;
          }
        }

        return {
          model,
          participations,
          wins,
          losses,
          winRate: Math.round(winRate * 10) / 10,
          avgScore: Math.round(avgScore * 100) / 100,
          representativeScore: Math.round(representativeScore * 100) / 100,
          topDomain: topDomId ? getDomainLabel(topDomId) : "\u2014",
        };
      }
    );

    return list.sort(
      (a, b) =>
        b.representativeScore - a.representativeScore ||
        b.avgScore - a.avgScore ||
        b.wins - a.wins
    );
  }, [evaluations]);

  const headToHead = useMemo(() => {
    if (!modelA || !modelB) return null;

    const byDebate = new Map<string, EvaluationRow[]>();
    for (const row of evaluations) {
      const list = byDebate.get(row.debate_id) ?? [];
      list.push(row);
      byDebate.set(row.debate_id, list);
    }

    let sharedDebates = 0;
    let aHigher = 0;
    let bHigher = 0;
    let ties = 0;

    for (const rows of byDebate.values()) {
      const rowA = rows.find((r) => r.participant_model === modelA);
      const rowB = rows.find((r) => r.participant_model === modelB);
      if (rowA && rowB) {
        sharedDebates += 1;
        if (rowA.persuasion_score > rowB.persuasion_score) aHigher += 1;
        else if (rowB.persuasion_score > rowA.persuasion_score) bHigher += 1;
        else ties += 1;
      }
    }

    const statsA = leaderboard.find((l) => l.model === modelA);
    const statsB = leaderboard.find((l) => l.model === modelB);

    return {
      sharedDebates,
      aHigher,
      bHigher,
      ties,
      avgA: statsA?.avgScore ?? 0,
      avgB: statsB?.avgScore ?? 0,
    };
  }, [evaluations, leaderboard, modelA, modelB]);

  const orchestratorBreakdown = useMemo(() => {
    const map = new Map<
      string,
      { count: number; sum: number; winnerCount: number }
    >();
    for (const row of evaluations) {
      const orch = row.orchestrator_model || "auto";
      const cur = map.get(orch) ?? { count: 0, sum: 0, winnerCount: 0 };
      cur.count += 1;
      cur.sum += row.persuasion_score;
      if (row.is_winner) cur.winnerCount += 1;
      map.set(orch, cur);
    }

    return Array.from(map.entries())
      .map(([orch, info]) => ({
        orchestrator: orch,
        evaluationsCount: info.count,
        avgGivenScore:
          info.count > 0 ? Math.round((info.sum / info.count) * 100) / 100 : 0,
        winnersRecorded: info.winnerCount,
      }))
      .sort((a, b) => b.evaluationsCount - a.evaluationsCount);
  }, [evaluations]);

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-6xl mx-auto space-y-8">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">
              Hall of Fame \u2014 Force de persuasion
            </h1>
            <p className="text-sm text-slate-400">
              Classement objectif bas\u00e9 sur la force argumentative \u00e9valu\u00e9e par l&apos;orchestrateur (0\u2013100)
            </p>
          </div>
          <div className="flex items-center gap-3">
            <Link
              className="rounded-lg border border-indigo-700/60 bg-indigo-950/60 px-3.5 py-1.5 text-sm text-indigo-300 hover:bg-indigo-900/60 transition"
              href="/profil"
            >
              Profil
            </Link>
            <Link
              className="rounded-lg border border-slate-700 bg-slate-900/90 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-800 transition"
              href="/"
            >
              Retour \u00e0 l&apos;ar\u00e8ne
            </Link>
          </div>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-sm font-semibold text-slate-200">
              Filtres dynamiques
            </h2>
            <span className="text-xs text-slate-400">
              {evaluations.length} \u00e9valuation(s) retenue(s)
            </span>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
            <div>
              <label className="block text-xs text-slate-400 mb-1">Domaine</label>
              <select
                value={selectedDomain}
                onChange={(e) => {
                  setSelectedDomain(e.target.value);
                  setSelectedSubdomain("all");
                }}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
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
                value={selectedSubdomain}
                onChange={(e) => setSelectedSubdomain(e.target.value)}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les sous-domaines</option>
                {availableSubdomains.map((sub) => (
                  <option key={sub.id} value={sub.id}>
                    {sub.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">Format</label>
              <select
                value={selectedMode}
                onChange={(e) => setSelectedMode(e.target.value)}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">D\u00e9bat &amp; Duel</option>
                <option value="debate">D\u00e9bat multi-perspectives</option>
                <option value="dialogue">Duel (dialogue)</option>
              </select>
            </div>

            <div>
              <label className="block text-xs text-slate-400 mb-1">
                Orchestrateur juge
              </label>
              <select
                value={selectedOrchestrator}
                onChange={(e) => setSelectedOrchestrator(e.target.value)}
                className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
              >
                <option value="all">Tous les orchestrateurs</option>
                {orchestratorOptions.map((orch) => (
                  <option key={orch} value={orch}>
                    {orch}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </section>

        {errorMsg && (
          <p className="text-sm text-rose-400 bg-rose-950/40 border border-rose-800/50 rounded-lg p-3">
            {errorMsg}
          </p>
        )}

        {loading ? (
          <div className="rounded-xl border border-slate-800 bg-slate-900/90 p-8 text-center text-sm text-slate-400">
            Chargement des statistiques...
          </div>
        ) : (
          <>
            <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <h2 className="text-base font-semibold">
                  Classement g\u00e9n\u00e9ral des mod\u00e8les
                </h2>
                <span className="text-xs text-slate-400">
                  Score repr\u00e9sentatif = moyenne bay\u00e9sienne pond\u00e9r\u00e9e par le volume de participations
                </span>
              </div>

              {leaderboard.length === 0 ? (
                <p className="text-xs text-slate-400">
                  Aucune \u00e9valuation enregistr\u00e9e pour ces crit\u00e8res. Lancez un d\u00e9bat ou un duel pour alimenter le Hall of Fame.
                </p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-left border-collapse text-xs">
                    <thead>
                      <tr className="border-b border-slate-800 text-slate-400">
                        <th className="py-2.5 px-2">#</th>
                        <th className="py-2.5 px-2">Mod\u00e8le participant</th>
                        <th className="py-2.5 px-2">Score repr\u00e9sentatif</th>
                        <th className="py-2.5 px-2">Score moyen</th>
                        <th className="py-2.5 px-2">Participations</th>
                        <th className="py-2.5 px-2">Victoires / D\u00e9faites</th>
                        <th className="py-2.5 px-2">% Victoires</th>
                        <th className="py-2.5 px-2">Domaine dominant</th>
                      </tr>
                    </thead>
                    <tbody>
                      {leaderboard.map((item, idx) => (
                        <tr
                          key={item.model}
                          className="border-b border-slate-800/60 hover:bg-slate-800/30"
                        >
                          <td className="py-2.5 px-2 font-semibold text-indigo-300">
                            {idx + 1}
                          </td>
                          <td className="py-2.5 px-2 font-mono text-emerald-300 break-all">
                            {item.model}
                          </td>
                          <td className="py-2.5 px-2 font-semibold text-amber-300">
                            {item.representativeScore.toFixed(1)} / 100
                          </td>
                          <td className="py-2.5 px-2 text-slate-200">
                            {item.avgScore.toFixed(1)} / 100
                          </td>
                          <td className="py-2.5 px-2 text-slate-300">
                            {item.participations}
                          </td>
                          <td className="py-2.5 px-2 text-slate-300">
                            {item.wins}V / {item.losses}D
                          </td>
                          <td className="py-2.5 px-2 text-slate-300">
                            {item.winRate.toFixed(1)}%
                          </td>
                          <td className="py-2.5 px-2 text-slate-400">
                            {item.topDomain}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>

            <section className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
                <h2 className="text-base font-semibold">
                  Comparateur t\u00eate-\u00e0-t\u00eate (Face-\u00e0-face)
                </h2>
                {leaderboard.length < 1 ? (
                  <p className="text-xs text-slate-400">
                    Donn\u00e9es insuffisantes pour comparer deux mod\u00e8les.
                  </p>
                ) : (
                  <>
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                      <div>
                        <label className="block text-xs text-slate-400 mb-1">
                          Mod\u00e8le A
                        </label>
                        <select
                          value={modelA}
                          onChange={(e) => setModelA(e.target.value)}
                          className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
                        >
                          {leaderboard.map((m) => (
                            <option key={m.model} value={m.model}>
                              {m.model}
                            </option>
                          ))}
                        </select>
                      </div>
                      <div>
                        <label className="block text-xs text-slate-400 mb-1">
                          Mod\u00e8le B
                        </label>
                        <select
                          value={modelB}
                          onChange={(e) => setModelB(e.target.value)}
                          className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-2.5 py-2 text-xs text-slate-100"
                        >
                          {leaderboard.map((m) => (
                            <option key={m.model} value={m.model}>
                              {m.model}
                            </option>
                          ))}
                        </select>
                      </div>
                    </div>

                    {headToHead && (
                      <div className="rounded-lg border border-slate-800 bg-slate-950/90 p-4 space-y-2 text-xs">
                        <p className="text-slate-300">
                          D\u00e9bats / duels partag\u00e9s :{" "}
                          <strong className="text-indigo-300">
                            {headToHead.sharedDebates}
                          </strong>
                        </p>
                        <p className="text-slate-300">
                          Sup\u00e9riorit\u00e9 directe sur les matchs communs :{" "}
                          <strong className="text-emerald-400">
                            {headToHead.aHigher}
                          </strong>{" "}
                          pour Mod\u00e8le A \u00b7{" "}
                          <strong className="text-amber-300">
                            {headToHead.bHigher}
                          </strong>{" "}
                          pour Mod\u00e8le B \u00b7{" "}
                          <span className="text-slate-400">
                            {headToHead.ties} \u00e9galit\u00e9(s)
                          </span>
                        </p>
                        <p className="text-slate-400">
                          Score moyen global (filtre actif) :{" "}
                          <span className="text-slate-200">
                            {headToHead.avgA.toFixed(1)}
                          </span>{" "}
                          vs{" "}
                          <span className="text-slate-200">
                            {headToHead.avgB.toFixed(1)}
                          </span>
                        </p>
                      </div>
                    )}
                  </>
                )}
              </div>

              <div className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-4">
                <h2 className="text-base font-semibold">
                  Synth\u00e8se par LLM orchestrateur
                </h2>
                {orchestratorBreakdown.length === 0 ? (
                  <p className="text-xs text-slate-400">
                    Aucune donn\u00e9e d&apos;orchestrateur disponible.
                  </p>
                ) : (
                  <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse text-xs">
                      <thead>
                        <tr className="border-b border-slate-800 text-slate-400">
                          <th className="py-2 px-2">Orchestrateur</th>
                          <th className="py-2 px-2">Notes \u00e9mises</th>
                          <th className="py-2 px-2">Moyenne attribu\u00e9e</th>
                        </tr>
                      </thead>
                      <tbody>
                        {orchestratorBreakdown.map((o) => (
                          <tr
                            key={o.orchestrator}
                            className="border-b border-slate-800/60"
                          >
                            <td className="py-2 px-2 font-mono text-indigo-300 break-all">
                              {o.orchestrator}
                            </td>
                            <td className="py-2 px-2 text-slate-300">
                              {o.evaluationsCount}
                            </td>
                            <td className="py-2 px-2 text-slate-200">
                              {o.avgGivenScore.toFixed(1)} / 100
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            </section>

            <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3">
              <h2 className="text-base font-semibold">
                Derni\u00e8res \u00e9valuations enregistr\u00e9es
              </h2>
              <div className="space-y-2">
                {evaluations.slice(0, 20).map((ev) => (
                  <div
                    key={ev.id}
                    className="rounded-lg border border-slate-800 bg-slate-950/90 p-3 text-xs flex flex-wrap items-center justify-between gap-3"
                  >
                    <div className="space-y-1">
                      <p className="font-mono text-emerald-300">
                        {ev.participant_model}{" "}
                        {ev.is_winner && (
                          <span className="ml-1.5 rounded bg-amber-500/20 border border-amber-500/50 px-1.5 py-0.5 text-[10px] font-sans text-amber-300">
                            Meilleure persuasion
                          </span>
                        )}
                      </p>
                      <p className="text-slate-400">
                        {getDomainLabel(ev.domain_id)} \u00b7{" "}
                        {getSubdomainLabel(ev.domain_id, ev.subdomain_id)} \u00b7 Juge :{" "}
                        <span className="font-mono text-slate-300">
                          {ev.orchestrator_model}
                        </span>
                      </p>
                      {ev.judge_rationale && (
                        <p className="text-slate-300 italic">
                          \u00ab {ev.judge_rationale} \u00bb
                        </p>
                      )}
                    </div>
                    <div className="text-right">
                      <span className="text-sm font-semibold text-amber-300">
                        {Number(ev.persuasion_score).toFixed(1)} / 100
                      </span>
                    </div>
                  </div>
                ))}
              </div>
            </section>
          </>
        )}
      </div>
    </main>
  );
}