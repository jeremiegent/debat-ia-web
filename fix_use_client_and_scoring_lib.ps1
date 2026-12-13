$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$scoringPath = Join-Path $projectRoot "src\lib\scoring.ts"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) { throw "Introuvable : $homePath" }
if (-not (Test-Path $scoringPath)) { throw "Introuvable : $scoringPath" }

# 1. Reparer "use client"; en tete de src/app/page.tsx
$pageRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$pageRaw = [regex]::Replace($pageRaw, '(?m)^"use client";\s*\r?\n', '')
$pageRaw = '"use client";' + "`n`n" + $pageRaw.TrimStart() + "`n"
[System.IO.File]::WriteAllText($homePath, $pageRaw, $utf8NoBom)
Write-Host "OK - 'use client;' place en ligne 1 de src/app/page.tsx." -ForegroundColor Green

# 2. Ajouter les exports attendus dans src/lib/scoring.ts s'ils sont absents
$scoringRaw = ([System.IO.File]::ReadAllText($scoringPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$missingHelpers = @()
if ($scoringRaw -notmatch '\bexport\s+function\s+buildOrchestratorScoringPrompt\b') { $missingHelpers += "buildOrchestratorScoringPrompt" }
if ($scoringRaw -notmatch '\bexport\s+function\s+parseOrchestratorSharesFromText\b') { $missingHelpers += "parseOrchestratorSharesFromText" }
if ($scoringRaw -notmatch '\bexport\s+async\s+function\s+persistDebateEvaluation\b') { $missingHelpers += "persistDebateEvaluation" }

if ($missingHelpers.Count -gt 0) {
  $addition = @'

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
'@ -replace "`r`n", "`n"

  $scoringRaw = $scoringRaw.TrimEnd() + "`n" + $addition.TrimStart() + "`n"
  [System.IO.File]::WriteAllText($scoringPath, $scoringRaw, $utf8NoBom)
  Write-Host ("OK - Exports ajoutes a src/lib/scoring.ts : {0}" -f ($missingHelpers -join ", ")) -ForegroundColor Green
}

# 3. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
$pages = @{
  "home"          = Join-Path $projectRoot "src\app\page.tsx"
  "hall-of-fame"  = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
  "profil"        = Join-Path $projectRoot "src\app\profil\page.tsx"
  "documentation" = Join-Path $projectRoot "src\app\documentation\page.tsx"
  "guide-cles"    = Join-Path $projectRoot "src\app\guide-cles\page.tsx"
  "reset-pw"      = Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"
}

$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")
function Format-BerlinDateTime([datetime]$dt) {
  $utcDt = $dt.ToUniversalTime()
  $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
  $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
  return ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
}

$tsLines = @(
  "// Auto-generated page last-modified timestamps in German time (Europe/Berlin).",
  "export type PageTimestampKey =",
  '  | "home"',
  '  | "hall-of-fame"',
  '  | "profil"',
  '  | "documentation"',
  '  | "guide-cles"',
  '  | "reset-pw";',
  "",
  "export const PAGE_LAST_UPDATED_DE: Record<PageTimestampKey, string> = {"
)
foreach ($key in $pages.Keys) {
  $p = $pages[$key]
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $tsLines += ('  "{0}": "{1}",' -f $key, (Format-BerlinDateTime $lw))
  } else {
    $tsLines += ('  "{0}": "",' -f $key)
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green