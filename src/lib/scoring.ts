export interface ArenaPointInput {
  persuasionScore: number;
  isWinner: boolean;
  mode?: "debate" | "dialogue" | "multi-duel" | string;
}

export interface ArenaPointResult {
  pointsEarned: number;
  baseParticipationPoints: number;
  persuasionPoints: number;
  victoryBonus: number;
}

export function computeArenaPoints(input: ArenaPointInput): ArenaPointResult {
  const safeScore = Math.max(0, Math.min(100, Number(input.persuasionScore) || 0));
  const baseParticipationPoints = 10;
  const persuasionPoints = Math.round(safeScore * 0.5);
  const victoryBonus = input.isWinner
    ? input.mode === "dialogue"
      ? 25
      : input.mode === "multi-duel"
        ? 30
        : 20
    : 0;

  return {
    pointsEarned: baseParticipationPoints + persuasionPoints + victoryBonus,
    baseParticipationPoints,
    persuasionPoints,
    victoryBonus,
  };
}