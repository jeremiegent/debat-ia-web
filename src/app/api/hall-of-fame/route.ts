import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { computeArenaPoints } from "@/lib/scoring";

interface RawEvalRow {
  id: string;
  debate_id: string;
  domain_id?: string | null;
  subdomain_id?: string | null;
  mode?: string | null;
  orchestrator_model?: string | null;
  participant_model: string;
  participant_label?: string | null;
  persuasion_score: number | string;
  is_winner: boolean;
  judge_rationale?: string | null;
  created_at?: string | null;
}

interface RawDebateMeta {
  id: string;
  topic?: string | null;
  domain?: string | null;
  subdomain?: string | null;
  domain_id?: string | null;
  subdomain_id?: string | null;
  mode?: string | null;
  orchestrator_model?: string | null;
}

export async function GET(req: Request) {
  try {
    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace(/^Bearer\s+/i, "").trim();

    if (!token) {
      return NextResponse.json(
        { error: "Authentification requise pour consulter le Hall of Fame." },
        { status: 401 }
      );
    }

    const supabase = createClient(
      process.env.NEXT_PUBLIC_SUPABASE_URL!,
      process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
      {
        global: { headers: { Authorization: `Bearer ${token}` } },
      }
    );

    const {
      data: { user },
      error: authErr,
    } = await supabase.auth.getUser();

    if (authErr || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const url = new URL(req.url);
    const domainFilter = (url.searchParams.get("domainId") || "").trim();
    const subdomainFilter = (url.searchParams.get("subdomainId") || "").trim();
    const modeFilter = (url.searchParams.get("mode") || "").trim();

    const { data: evalRows, error: evalErr } = await supabase
      .from("debate_evaluations")
      .select("*")
      .order("created_at", { ascending: false })
      .limit(1000);

    if (evalErr) {
      return NextResponse.json(
        { error: `Erreur chargement evaluations : ${evalErr.message}` },
        { status: 500 }
      );
    }

    const rows = (evalRows ?? []) as RawEvalRow[];
    const debateIds = Array.from(
      new Set(rows.map((r) => r.debate_id).filter(Boolean))
    );

    const debateMap = new Map<string, RawDebateMeta>();
    if (debateIds.length > 0) {
      const { data: debatesData } = await supabase
        .from("debates")
        .select("id, topic, domain, subdomain, domain_id, subdomain_id, mode, orchestrator_model")
        .in("id", debateIds);

      for (const d of (debatesData ?? []) as RawDebateMeta[]) {
        debateMap.set(d.id, d);
      }
    }

    const filteredRows = rows.filter((r) => {
      const meta = debateMap.get(r.debate_id);
      const effectiveDomain = r.domain_id || meta?.domain_id || meta?.domain || "";
      const effectiveSubdomain =
        r.subdomain_id || meta?.subdomain_id || meta?.subdomain || "";
      const effectiveMode = r.mode || meta?.mode || "debate";

      if (domainFilter && domainFilter !== "all" && effectiveDomain !== domainFilter) {
        return false;
      }
      if (
        subdomainFilter &&
        subdomainFilter !== "all" &&
        effectiveSubdomain !== subdomainFilter
      ) {
        return false;
      }
      if (modeFilter && modeFilter !== "all" && effectiveMode !== modeFilter) {
        return false;
      }
      return true;
    });

    interface ModelAgg {
      model: string;
      evaluationsCount: number;
      winsCount: number;
      totalPoints: number;
      scoreSum: number;
      debateCount: number;
      dialogueCount: number;
      lastEvaluatedAt: string | null;
    }

    const modelStats = new Map<string, ModelAgg>();

    for (const r of filteredRows) {
      const meta = debateMap.get(r.debate_id);
      const effectiveMode: "debate" | "dialogue" =
        (r.mode || meta?.mode) === "dialogue" ? "dialogue" : "debate";
      const score = Number(r.persuasion_score) || 0;
      const isWin = Boolean(r.is_winner);
      const pts = computeArenaPoints({
        persuasionScore: score,
        isWinner: isWin,
        mode: effectiveMode,
      });

      const current = modelStats.get(r.participant_model) ?? {
        model: r.participant_model,
        evaluationsCount: 0,
        winsCount: 0,
        totalPoints: 0,
        scoreSum: 0,
        debateCount: 0,
        dialogueCount: 0,
        lastEvaluatedAt: r.created_at ?? null,
      };

      current.evaluationsCount += 1;
      current.winsCount += isWin ? 1 : 0;
      current.totalPoints += pts.pointsEarned;
      current.scoreSum += score;
      if (effectiveMode === "dialogue") {
        current.dialogueCount += 1;
      } else {
        current.debateCount += 1;
      }
      if (
        r.created_at &&
        (!current.lastEvaluatedAt || r.created_at > current.lastEvaluatedAt)
      ) {
        current.lastEvaluatedAt = r.created_at;
      }

      modelStats.set(r.participant_model, current);
    }

    const leaderboard = Array.from(modelStats.values())
      .map((m) => ({
        model: m.model,
        totalPoints: m.totalPoints,
        evaluationsCount: m.evaluationsCount,
        winsCount: m.winsCount,
        winRate:
          m.evaluationsCount > 0
            ? Math.round((m.winsCount / m.evaluationsCount) * 1000) / 10
            : 0,
        avgPersuasionScore:
          m.evaluationsCount > 0
            ? Math.round((m.scoreSum / m.evaluationsCount) * 10) / 10
            : 0,
        debateCount: m.debateCount,
        dialogueCount: m.dialogueCount,
        lastEvaluatedAt: m.lastEvaluatedAt,
      }))
      .sort((a, b) => {
        if (b.totalPoints !== a.totalPoints) return b.totalPoints - a.totalPoints;
        if (b.winsCount !== a.winsCount) return b.winsCount - a.winsCount;
        return b.avgPersuasionScore - a.avgPersuasionScore;
      });

    const recentEvaluations = filteredRows.slice(0, 30).map((r) => {
      const meta = debateMap.get(r.debate_id);
      const effectiveMode: "debate" | "dialogue" =
        (r.mode || meta?.mode) === "dialogue" ? "dialogue" : "debate";
      const score = Number(r.persuasion_score) || 0;
      const isWin = Boolean(r.is_winner);
      const pts = computeArenaPoints({
        persuasionScore: score,
        isWinner: isWin,
        mode: effectiveMode,
      });

      return {
        id: r.id,
        debateId: r.debate_id,
        topic: meta?.topic || "Sujet d'arene",
        domainId: r.domain_id || meta?.domain_id || meta?.domain || "",
        subdomainId:
          r.subdomain_id || meta?.subdomain_id || meta?.subdomain || "",
        mode: effectiveMode,
        orchestratorModel:
          r.orchestrator_model || meta?.orchestrator_model || "auto",
        participantModel: r.participant_model,
        participantLabel: r.participant_label || r.participant_model,
        persuasionScore: score,
        pointsEarned: pts.pointsEarned,
        isWinner: isWin,
        judgeRationale: r.judge_rationale || "",
        createdAt: r.created_at || null,
      };
    });

    return NextResponse.json({
      leaderboard,
      recentEvaluations,
      totalEvaluationsCount: filteredRows.length,
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur interne.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}