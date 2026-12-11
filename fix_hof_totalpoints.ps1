$ErrorActionPreference = "Stop"
$ProjectRoot = "C:\debat-ia-web"

function Write-Utf8NoBom {
  param(
    [string]$RelPath,
    [string]$Content
  )
  $FullPath = Join-Path -Path $ProjectRoot -ChildPath $RelPath
  $Parent = Split-Path -Parent $FullPath
  if (-not (Test-Path $Parent)) {
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
  }
  $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
  Write-Host "  [OK] $RelPath" -ForegroundColor Green
}

Write-Host "Correction totalPoints dans Hall of Fame et creation scoring.ts si besoin..." -ForegroundColor Cyan

# S'assurer que src/lib/scoring.ts existe
$scoringPath = Join-Path -Path $ProjectRoot -ChildPath "src\lib\scoring.ts"
if (-not (Test-Path $scoringPath)) {
  $scoringCode = @'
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
'@
  Write-Utf8NoBom -RelPath "src\lib\scoring.ts" -Content $scoringCode
}

$hofPagePath = Join-Path -Path $ProjectRoot -ChildPath "src\app\hall-of-fame\page.tsx"
if (Test-Path $hofPagePath) {
  $raw = [System.IO.File]::ReadAllText($hofPagePath, [System.Text.Encoding]::UTF8)

  if (-not $raw.Contains('computeArenaPoints')) {
    $raw = $raw.Replace(
      'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
      'import { UI_TEXT, type UiLang } from "@/lib/i18n";' + "`n" + 'import { computeArenaPoints } from "@/lib/scoring";'
    )
  }

  $raw = $raw -replace 'interface ModelRankingItem\s*\{[\s\S]*?\n\}', @'
interface ModelRankingItem {
  model: string;
  avgScore: number;
  totalPoints: number;
  evaluationsCount: number;
  winsCount: number;
  winRate: number;
}
'@

  $raw = $raw -replace 'const ranked:\s*ModelRankingItem\[\]\s*=\s*Array\.from\(byModel\.entries\(\)\)\.map\(\(\[model,\s*list\]\)\s*=>\s*\{[\s\S]*?\}\s*\)\s*;', @'
const ranked: ModelRankingItem[] = Array.from(byModel.entries())
          .map(([model, list]) => {
            const avgScore = Number(
              (list.reduce((s, x) => s + x.score, 0) / list.length).toFixed(2)
            );
            const totalPoints = list.reduce(
              (s, x) =>
                s +
                computeArenaPoints({
                  persuasionScore: x.score,
                  isWinner: x.isWinner,
                  mode: x.mode === "dialogue" ? "dialogue" : "debate",
                }).pointsEarned,
              0
            );
            const winsCount = list.filter((x) => x.isWinner).length;
            const winRate = Number(
              ((winsCount / list.length) * 100).toFixed(1)
            );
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
'@

  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($hofPagePath, $raw, $utf8NoBom)
  Write-Host "  [OK] src\app\hall-of-fame\page.tsx" -ForegroundColor Green
}

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}