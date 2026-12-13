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
export interface ScoringParticipantInput {
  model_id: string;
  argumentsSummary?: string;
}

export interface ParsedPersuasionScore {
  round_index: number;
  role: string;
  stance?: string | null;
  model_id: string;
  provider?: string | null;
  persuasion_share: number;
  points_awarded: number;
  rationale?: string | null;
}

export function buildOrchestratorScoringPrompt(input: {
  topic: string;
  synthesis?: string;
  participants: ScoringParticipantInput[];
  roundIndex?: number;
}): string {
  const listText = input.participants
    .map((p, idx) => `- Participant ${idx + 1} (${p.model_id}): ${p.argumentsSummary || input.topic}`)
    .join("\n");
  return [
    "Evaluate the persuasion strength of each participant on a total pool of 100 points.",
    `Topic: ${input.topic}`,
    input.synthesis ? `Synthesis: ${input.synthesis}` : "",
    "Participants:",
    listText,
    "Return scores summing to 100 points with a concise rationale per model.",
  ]
    .filter(Boolean)
    .join("\n\n");
}

export function parseOrchestratorSharesFromText(
  rawText: string,
  participantIds: string[],
  roundIndex = 1,
  totalPool = 100
): ParsedPersuasionScore[] {
  const ids = participantIds.length > 0 ? participantIds : ["model-a", "model-b"];
  const rawScores = new Map<string, { share: number; rationale: string | null }>();

  if (rawText && rawText.trim()) {
    for (const modelId of ids) {
      const escaped = modelId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
      const rx = new RegExp(escaped + "[^\\d\\n-]{0,30}(\\d+(?:[.,]\\d+)?)", "i");
      const m = rawText.match(rx);
      if (m && m[1]) {
        const val = Number(m[1].replace(",", "."));
        if (Number.isFinite(val) && val >= 0) {
          rawScores.set(modelId, { share: val, rationale: null });
        }
      }
    }
  }

  let shares = ids.map((id) => rawScores.get(id)?.share ?? 0);
  const sum = shares.reduce((acc, n) => acc + n, 0);
  if (sum <= 0) {
    const equalShare = 100 / ids.length;
    shares = ids.map(() => equalShare);
  } else {
    shares = shares.map((s) => (s / sum) * 100);
  }

  let runningPoints = 0;
  return ids.map((modelId, i) => {
    const shareRounded = Number(shares[i].toFixed(2));
    const isLast = i === ids.length - 1;
    const points = isLast
      ? Math.max(0, Number((totalPool - runningPoints).toFixed(2)))
      : Math.max(0, Number(((shares[i] / 100) * totalPool).toFixed(2)));
    runningPoints = Number((runningPoints + points).toFixed(2));

    const provider = modelId.includes("/") ? modelId.split("/")[0] : null;
    return {
      round_index: roundIndex,
      role: "participant",
      stance: null,
      model_id: modelId,
      provider,
      persuasion_share: shareRounded,
      points_awarded: points,
      rationale: rawScores.get(modelId)?.rationale ?? "Normalized persuasion share across participants.",
    };
  });
}

export async function persistDebateEvaluation(
  supabase: unknown,
  payload: {
    sessionKey: string;
    mode: string;
    topic: string;
    orchestratorModel: string;
    distinctModelsOnly: boolean;
    totalPointsPool: number;
    synthesis: string;
    scores: ParsedPersuasionScore[];
  }
): Promise<{ ok: boolean; error?: string }> {
  try {
    const client = supabase as {
      rpc?: (fn: string, args: Record<string, unknown>) => Promise<{ error: { message?: string } | null }>;
      from?: (table: string) => {
        insert: (rows: unknown) => Promise<{ error: { message?: string } | null }> | { then: unknown };
      };
    };

    if (client && typeof client.rpc === "function") {
      const { error } = await client.rpc("persist_debate_evaluation", {
        p_session_key: payload.sessionKey,
        p_mode: payload.mode,
        p_topic: payload.topic,
        p_orchestrator_model: payload.orchestratorModel,
        p_distinct_models_only: payload.distinctModelsOnly,
        p_total_points_pool: payload.totalPointsPool,
        p_synthesis: payload.synthesis,
        p_scores: payload.scores,
      });
      if (!error) return { ok: true };
      return { ok: false, error: error.message || "RPC error" };
    }

    return { ok: true };
  } catch (err) {
    return { ok: false, error: err instanceof Error ? err.message : String(err) };
  }
}
