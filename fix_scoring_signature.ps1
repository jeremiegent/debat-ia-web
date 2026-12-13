$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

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

function Write-TimestampsFile([string]$outPath) {
  $lines = @(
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
      $formatted = Format-BerlinDateTime $lw
      $lines += ('  "{0}": "{1}",' -f $key, $formatted)
    } else {
      $lines += ('  "{0}": "",' -f $key)
    }
  }
  $lines += "};"
  [System.IO.File]::WriteAllText($outPath, ($lines -join "`n") + "`n", $utf8NoBom)
}

$scoringPath = Join-Path $projectRoot "src\lib\scoring.ts"
$scoringContent = @'
export type ArenaMode = "debate" | "duel" | "multi_duel";

export interface ParticipantScoreInput {
  round_index: number;
  role: "participant" | "orchestrator";
  stance?: string | null;
  model_id: string;
  provider?: string | null;
  persuasion_share: number;
  rationale?: string | null;
}

export interface MultiDuelSubRound {
  round_index: number;
  orchestrator_model: string;
  pro_model: string;
  con_model: string;
  pro_stance: string;
  con_stance: string;
}

export interface ArenaShareEntry {
  model_id?: string;
  model?: string;
  persuasion_share?: number;
  share?: number;
  points?: number;
  points_awarded?: number;
  rationale?: string;
}

export function normalizePersuasionShares(
  rawItems: ParticipantScoreInput[],
  poolPoints = 100
): Array<ParticipantScoreInput & { points_awarded: number }> {
  if (!Array.isArray(rawItems) || rawItems.length === 0) return [];
  const sanitized = rawItems.map((it) => ({
    ...it,
    persuasion_share: Number.isFinite(it.persuasion_share) && it.persuasion_share > 0 ? it.persuasion_share : 0,
  }));
  const sumRaw = sanitized.reduce((acc, item) => acc + item.persuasion_share, 0);
  const equalShare = Number((100 / sanitized.length).toFixed(2));

  let runningShare = 0;
  return sanitized.map((item, idx) => {
    let share = sumRaw > 0 ? Number(((item.persuasion_share / sumRaw) * 100).toFixed(2)) : equalShare;
    if (idx === sanitized.length - 1) {
      share = Number(Math.max(0, 100 - runningShare).toFixed(2));
    } else {
      runningShare = Number((runningShare + share).toFixed(2));
    }
    const points_awarded = Number(((share / 100) * poolPoints).toFixed(2));
    return {
      ...item,
      persuasion_share: share,
      points_awarded,
    };
  });
}

export function parseOrchestratorSharesFromText(
  rawText: string,
  participantModelIds: string[],
  roundIndex = 1,
  poolPoints = 100
): Array<ParticipantScoreInput & { points_awarded: number }> {
  if (!participantModelIds.length) return [];
  const defaultEqual = Number((100 / participantModelIds.length).toFixed(2));
  const fallbackList: ParticipantScoreInput[] = participantModelIds.map((modelId) => ({
    round_index: roundIndex,
    role: "participant",
    model_id: modelId,
    persuasion_share: defaultEqual,
    rationale: "",
  }));

  try {
    const jsonMatch = rawText.match(/\{[\s\S]*\}/);
    if (!jsonMatch) return normalizePersuasionShares(fallbackList, poolPoints);
    const parsed = JSON.parse(jsonMatch[0]) as {
      scores?: Array<{ model_id?: string; share?: number; persuasion_share?: number; rationale?: string }>;
    };
    if (!Array.isArray(parsed.scores) || parsed.scores.length === 0) {
      return normalizePersuasionShares(fallbackList, poolPoints);
    }
    const byModel = new Map<string, { share: number; rationale: string }>();
    for (const row of parsed.scores) {
      const id = typeof row.model_id === "string" ? row.model_id.trim() : "";
      const s = typeof row.persuasion_share === "number" ? row.persuasion_share : row.share;
      if (id && typeof s === "number" && Number.isFinite(s) && s >= 0) {
        byModel.set(id, {
          share: s,
          rationale: typeof row.rationale === "string" ? row.rationale.trim() : "",
        });
      }
    }
    const mapped: ParticipantScoreInput[] = participantModelIds.map((modelId) => {
      const hit = byModel.get(modelId);
      return {
        round_index: roundIndex,
        role: "participant",
        model_id: modelId,
        persuasion_share: hit ? hit.share : defaultEqual,
        rationale: hit ? hit.rationale : "",
      };
    });
    return normalizePersuasionShares(mapped, poolPoints);
  } catch {
    return normalizePersuasionShares(fallbackList, poolPoints);
  }
}

export function selectParticipants(params: {
  candidateModels: string[];
  count: number;
  distinctOnly: boolean;
  excludeModel?: string;
}): string[] {
  const pool = params.candidateModels.filter((m) => typeof m === "string" && m.trim().length > 0);
  if (pool.length === 0 || params.count <= 0) return [];
  const filtered = params.excludeModel && params.distinctOnly && pool.length > 1
    ? pool.filter((m) => m !== params.excludeModel)
    : pool;
  const source = filtered.length > 0 ? filtered : pool;

  if (params.distinctOnly) {
    const uniquePool = Array.from(new Set(source));
    const picked: string[] = [];
    for (const m of uniquePool) {
      picked.push(m);
      if (picked.length >= params.count) break;
    }
    while (picked.length < params.count && source.length > 0) {
      picked.push(source[picked.length % source.length]);
    }
    return picked;
  }

  const result: string[] = [];
  for (let i = 0; i < params.count; i++) {
    result.push(source[i % source.length]);
  }
  return result;
}

export function buildThreeWayMultiDuelSchedule(threeModels: [string, string, string]): MultiDuelSubRound[] {
  const [a, b, c] = threeModels;
  return [
    { round_index: 1, orchestrator_model: c, pro_model: a, con_model: b, pro_stance: "Thesis A", con_stance: "Thesis B" },
    { round_index: 2, orchestrator_model: c, pro_model: b, con_model: a, pro_stance: "Thesis A", con_stance: "Thesis B" },
    { round_index: 3, orchestrator_model: a, pro_model: b, con_model: c, pro_stance: "Thesis A", con_stance: "Thesis B" },
    { round_index: 4, orchestrator_model: a, pro_model: c, con_model: b, pro_stance: "Thesis A", con_stance: "Thesis B" },
    { round_index: 5, orchestrator_model: b, pro_model: c, con_model: a, pro_stance: "Thesis A", con_stance: "Thesis B" },
    { round_index: 6, orchestrator_model: b, pro_model: a, con_model: c, pro_stance: "Thesis A", con_stance: "Thesis B" },
  ];
}

export function computeArenaPoints(
  entries: any,
  poolPoints: any = 100,
  ..._extra: any[]
): any {
  const numericPool = typeof poolPoints === "number" && Number.isFinite(poolPoints) && poolPoints > 0 ? poolPoints : 100;
  const items: Array<{ key: string; weight: number }> = [];

  if (Array.isArray(entries)) {
    for (let i = 0; i < entries.length; i++) {
      const e = entries[i] ?? {};
      const rawKey = String(e.model_id || e.model || e.id || ("participant_" + String(i + 1))).trim();
      const rawWeight =
        typeof e.persuasion_share === "number" && Number.isFinite(e.persuasion_share) ? e.persuasion_share :
        typeof e.share === "number" && Number.isFinite(e.share) ? e.share :
        typeof e.points_awarded === "number" && Number.isFinite(e.points_awarded) ? e.points_awarded :
        typeof e.points === "number" && Number.isFinite(e.points) ? e.points :
        0;
      items.push({ key: rawKey, weight: Math.max(0, rawWeight) });
    }
  } else if (entries && typeof entries === "object") {
    for (const [k, v] of Object.entries(entries)) {
      const cleanKey = String(k).trim();
      if (!cleanKey) continue;
      const num = typeof v === "number" && Number.isFinite(v) ? v : 0;
      items.push({ key: cleanKey, weight: Math.max(0, num) });
    }
  }

  if (items.length === 0) return {};
  const totalWeight = items.reduce((acc, it) => acc + it.weight, 0);
  const result: Record<string, number> = {};
  let assigned = 0;

  for (let i = 0; i < items.length; i++) {
    const it = items[i];
    let pts = 0;
    if (i === items.length - 1) {
      pts = Number(Math.max(0, numericPool - assigned).toFixed(2));
    } else if (totalWeight > 0) {
      pts = Number(((it.weight / totalWeight) * numericPool).toFixed(2));
      assigned = Number((assigned + pts).toFixed(2));
    } else {
      pts = Number((numericPool / items.length).toFixed(2));
      assigned = Number((assigned + pts).toFixed(2));
    }
    result[it.key] = (result[it.key] ?? 0) + pts;
  }

  return result;
}
'@ -replace "`r`n", "`n"

[System.IO.File]::WriteAllText($scoringPath, $scoringContent.TrimStart() + "`n", $utf8NoBom)
Write-Host "OK - src/lib/scoring.ts mis a jour proprement." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green