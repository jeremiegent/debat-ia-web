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

Write-Host "Correction types TypeScript et affichage points / Hall of Fame..." -ForegroundColor Cyan

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Corriger src/app/api/debate/route.ts
$debateRoutePath = Join-Path -Path $ProjectRoot -ChildPath "src\app\api\debate\route.ts"
if (Test-Path $debateRoutePath) {
  $raw = [System.IO.File]::ReadAllText($debateRoutePath, [System.Text.Encoding]::UTF8)

  if (-not $raw.Contains('computeArenaPoints')) {
    $raw = $raw.Replace(
      'import { decryptSecret } from "@/lib/crypto";',
      'import { decryptSecret } from "@/lib/crypto";' + "`n" + 'import { computeArenaPoints } from "@/lib/scoring";'
    )
  }

  $raw = $raw -replace 'const savedEvaluations:\s*Array<\{[\s\S]*?\}>\s*=\s*\[\];', @'
const savedEvaluations: Array<{
          participantIndex: number;
          participantModel: string;
          participantLabel: string;
          persuasionScore: number;
          pointsEarned: number;
          isWinner: boolean;
          judgeRationale: string;
        }> = [];
'@

  $raw = $raw -replace 'savedEvaluations\.push\(\{[\s\S]*?judgeRationale:\s*r\.judge_rationale\s*\?\?\s*""[\s\S]*?\}\);', @'
const ptsInfo = computeArenaPoints({
              persuasionScore: r.persuasion_score,
              isWinner: r.is_winner,
              mode: isDialogueMode ? "dialogue" : "debate",
            });
            savedEvaluations.push({
              participantIndex:
                scoredRows.find(
                  (s) =>
                    s.participantModel === r.participant_model &&
                    s.participantLabel === r.participant_label
                )?.participantIndex ?? 0,
              participantModel: r.participant_model,
              participantLabel: r.participant_label,
              persuasionScore: r.persuasion_score,
              pointsEarned: ptsInfo.pointsEarned,
              isWinner: r.is_winner,
              judgeRationale: r.judge_rationale ?? "",
            });
'@

  [System.IO.File]::WriteAllText($debateRoutePath, $raw, $utf8NoBom)
  Write-Host "  [OK] src\app\api\debate\route.ts" -ForegroundColor Green
}

# 2. Corriger src/app/page.tsx
$homePagePath = Join-Path -Path $ProjectRoot -ChildPath "src\app\page.tsx"
if (Test-Path $homePagePath) {
  $raw = [System.IO.File]::ReadAllText($homePagePath, [System.Text.Encoding]::UTF8)

  if (-not $raw.Contains('computeArenaPoints')) {
    $raw = $raw.Replace(
      'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
      'import { UI_TEXT, type UiLang } from "@/lib/i18n";' + "`n" + 'import { computeArenaPoints } from "@/lib/scoring";'
    )
  }

  $raw = $raw -replace 'interface EvaluationResultItem\s*\{[\s\S]*?\n\}', @'
interface EvaluationResultItem {
  participantIndex?: number;
  participant_model: string;
  participant_label?: string;
  participantLabel?: string;
  persuasion_score?: number;
  persuasionScore?: number;
  pointsEarned?: number;
  is_winner?: boolean;
  isWinner?: boolean;
  judge_rationale?: string | null;
  judgeRationale?: string | null;
}
'@

  $raw = $raw -replace 'interface ParticipantCard\s*\{[\s\S]*?\n\}', @'
interface ParticipantCard {
  index: number;
  label: string;
  modelUsed: string;
  turn1: string | null;
  turn1Tokens: number | null;
  turn2: string | null;
  turn2Tokens: number | null;
  persuasionScore: number | null;
  pointsEarned: number | null;
  isWinner: boolean;
  judgeRationale: string | null;
  loading: boolean;
}
'@

  $raw = $raw -replace 'judgeRationale:\s*matchedEval\?\.judge_rationale\s*\?\?\s*matchedEval\?\.judgeRationale\s*\?\?\s*null,\s*loading:\s*false,', @'
judgeRationale:
              matchedEval?.judge_rationale ?? matchedEval?.judgeRationale ?? null,
            pointsEarned: matchedEval
              ? computeArenaPoints({
                  persuasionScore: Number(
                    matchedEval.persuasion_score ?? matchedEval.persuasionScore ?? 0
                  ),
                  isWinner: Boolean(matchedEval.is_winner ?? matchedEval.isWinner),
                  mode: "debate",
                }).pointsEarned
              : null,
            loading: false,
'@

  $raw = $raw -replace 'judgeRationale:\s*null,\s*loading:\s*true,', @'
judgeRationale: null,
            pointsEarned: null,
            loading: true,
'@

  $raw = $raw -replace 'Force de persuasion : \{card\.persuasionScore\.toFixed\(1\)\} / 100', @'
Force de persuasion : {card.persuasionScore.toFixed(1)} / 100{typeof card.pointsEarned === "number" ? ` · +${card.pointsEarned} pts` : ""}
'@

  [System.IO.File]::WriteAllText($homePagePath, $raw, $utf8NoBom)
  Write-Host "  [OK] src\app\page.tsx" -ForegroundColor Green
}

# 3. Corriger src/app/hall-of-fame/page.tsx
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

  $raw = $raw -replace 'interface RecentEvaluationItem\s*\{[\s\S]*?\n\}', @'
interface RecentEvaluationItem {
  id: string;
  debateId: string;
  topic: string;
  domainId: string;
  subdomainId: string;
  mode: string;
  orchestratorModel: string;
  participantModel: string;
  participantLabel: string;
  persuasionScore: number;
  pointsEarned?: number;
  isWinner: boolean;
  judgeRationale: string;
  createdAt: string;
}
'@

  if ($raw.Contains('setLeaderboard(') -and -not $raw.Contains('totalPoints:')) {
    $raw = $raw.Replace(
      'const avgScore = Number((list.reduce((s, x) => s + x.score, 0) / list.length).toFixed(2));',
      'const avgScore = Number((list.reduce((s, x) => s + x.score, 0) / list.length).toFixed(2));' + "`n" + '          const totalPoints = list.reduce((s, x) => s + computeArenaPoints({ persuasionScore: x.score, isWinner: x.isWinner, mode: x.mode === "dialogue" ? "dialogue" : "debate" }).pointsEarned, 0);'
    )
    $raw = $raw.Replace(
      'avgScore,',
      'avgScore,' + "`n" + '            totalPoints,'
    )
    $raw = $raw.Replace(
      'return b.avgScore - a.avgScore;',
      'if (b.totalPoints !== a.totalPoints) return b.totalPoints - a.totalPoints;' + "`n" + '          return b.avgScore - a.avgScore;'
    )
  }

  $raw = $raw -replace '\{row\.winRate\.toFixed\(1\)\}%', '{row.totalPoints} pts ({row.winRate.toFixed(1)}%)'
  $raw = $raw -replace '\{item\.persuasionScore\.toFixed\(1\)\} / 100', '{item.persuasionScore.toFixed(1)} / 100 · +{typeof item.pointsEarned === "number" ? item.pointsEarned : computeArenaPoints({ persuasionScore: item.persuasionScore, isWinner: item.isWinner, mode: item.mode === "dialogue" ? "dialogue" : "debate" }).pointsEarned} pts'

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