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