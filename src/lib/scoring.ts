export interface PointsCalculationInput {
  persuasionScore: number;
  isWinner: boolean;
  mode: "debate" | "dialogue";
}

export interface PointsCalculationResult {
  pointsEarned: number;
  participationPoints: number;
  persuasionBonus: number;
  winBonus: number;
}

export function computeArenaPoints(
  input: PointsCalculationInput
): PointsCalculationResult {
  const clampedPersuasion = Math.min(100, Math.max(0, Number(input.persuasionScore) || 0));
  const participationPoints = 10;
  const persuasionBonus = Math.round(clampedPersuasion * 0.5);
  const winBonus = input.isWinner ? (input.mode === "dialogue" ? 25 : 20) : 0;
  const pointsEarned = participationPoints + persuasionBonus + winBonus;

  return {
    pointsEarned,
    participationPoints,
    persuasionBonus,
    winBonus,
  };
}