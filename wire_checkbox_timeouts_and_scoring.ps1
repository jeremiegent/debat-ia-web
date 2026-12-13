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

# 1. Enrichir src/lib/scoring.ts avec buildOrchestratorScoringPrompt et persistDebateEvaluation
$scoringPath = Join-Path $projectRoot "src\lib\scoring.ts"
if (Test-Path $scoringPath) {
  $rawScoring = ([System.IO.File]::ReadAllText($scoringPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  if (-not $rawScoring.Contains("export function buildOrchestratorScoringPrompt")) {
    $extraScoring = @'

export function buildOrchestratorScoringPrompt(params: {
  topic: string;
  synthesis: string;
  participants: Array<{ model_id: string; stance?: string | null; argumentsSummary: string }>;
  roundIndex?: number;
}): string {
  const round = params.roundIndex ?? 1;
  const lines = params.participants.map(
    (p, idx) =>
      `- Participant ${idx + 1}: model_id="${p.model_id}"${p.stance ? ` | stance="${p.stance}"` : ""} | arguments="${p.argumentsSummary}"`
  );
  return [
    `You are the debate orchestrator evaluating round ${round} persuasion.`,
    `Topic: ${params.topic}`,
    `Synthesis: ${params.synthesis}`,
    `Distribute a total pool of exactly 100 persuasion_share points across the participants below based on argument strength and persuasiveness.`,
    `Participants:`,
    ...lines,
    `Respond ONLY with valid JSON in this exact format:`,
    `{"scores":[{"model_id":"...","persuasion_share":60,"rationale":"..."},{"model_id":"...","persuasion_share":40,"rationale":"..."}]}`,
  ].join("\n");
}

export async function persistDebateEvaluation(
  supabaseClient: {
    rpc: (
      fn: string,
      args: Record<string, unknown>
    ) => PromiseLike<{ data: unknown; error: { message?: string } | null }>;
  },
  params: {
    sessionKey: string;
    mode: ArenaMode;
    topic: string;
    orchestratorModel: string;
    distinctModelsOnly: boolean;
    totalPointsPool?: number;
    synthesis: string;
    scores: Array<ParticipantScoreInput & { points_awarded?: number }>;
  }
): Promise<{ ok: boolean; error?: string }> {
  const pool = typeof params.totalPointsPool === "number" && params.totalPointsPool > 0 ? params.totalPointsPool : 100;
  const normalized = normalizePersuasionShares(params.scores, pool);
  const { error } = await supabaseClient.rpc("record_debate_evaluation", {
    p_session_key: params.sessionKey,
    p_mode: params.mode,
    p_topic: params.topic,
    p_orchestrator_model: params.orchestratorModel,
    p_distinct_models_only: Boolean(params.distinctModelsOnly),
    p_total_points_pool: pool,
    p_synthesis: params.synthesis,
    p_scores: normalized,
  });
  if (error) {
    return { ok: false, error: error.message || "RPC error" };
  }
  return { ok: true };
}
'@ -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText($scoringPath, $rawScoring.TrimEnd() + $extraScoring + "`n", $utf8NoBom)
    Write-Host "OK - Helpers d'evaluation orchestrateur ajoutes dans src/lib/scoring.ts." -ForegroundColor Green
  }
}

# 2. Ajouter la checkbox LLMs distincts et renseigner les options des select de timeout dans src/app/page.tsx
$homePath = $pages["home"]
if (Test-Path $homePath) {
  $rawHome = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $linesHome = $rawHome -split "`n"
  $outHome = New-Object System.Collections.Generic.List[string]
  $checkboxAdded = $false

  for ($i = 0; $i -lt $linesHome.Count; $i++) {
    $ln = $linesHome[$i]
    $outHome.Add($ln)

    # Inserer la checkbox LLMs distincts juste apres la declaration d'etat distinctModelsOnly
    if (-not $checkboxAdded -and ($ln -match 'const\s*\[\s*distinctModelsOnly\s*,') -and ($ln -match '\]\s*=')) {
      $checkboxAdded = $true
    }
  }

  # Injecter le bloc JSX de la checkbox LLMs distincts juste avant le bouton principal de lancement si absent
  $joinedHome = ($outHome.ToArray()) -join "`n"
  if (-not $joinedHome.Contains('id="distinctModelsOnlyCheckbox"')) {
    $checkboxJsx = @(
      '            <label htmlFor="distinctModelsOnlyCheckbox" className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-slate-700/80 bg-slate-900/70 px-3 py-1.5 text-xs font-medium text-slate-200">',
      '              <input',
      '                id="distinctModelsOnlyCheckbox"',
      '                type="checkbox"',
      '                checked={distinctModelsOnly}',
      '                onChange={(e) => setDistinctModelsOnly(e.target.checked)}',
      '                className="h-4 w-4 rounded border-slate-600 bg-slate-950 text-indigo-500 focus:ring-indigo-500"',
      '              />',
      '              <span>{trDb("home.distinct_models_only")}</span>',
      '            </label>'
    ) -join "`n"

    # Placer juste avant le premier <button type="submit" ou avant le bouton de lancement principal
    $submitMatch = [regex]::Match($joinedHome, '<button\s+type="submit"')
    if ($submitMatch.Success) {
      $joinedHome = $joinedHome.Insert($submitMatch.Index, $checkboxJsx + "`n")
    }
  }

  # Remplir les <select> vides de timeout (qui contiennent timeoutSec ou Timeout) avec des options dynamiques 15s -> 120s
  $timeoutSelectPattern = '(<select[^>]*(?:timeout|Timeout)[^>]*>)(\s*)(</select>)'
  $joinedHome = [regex]::Replace($joinedHome, $timeoutSelectPattern, {
    param($m)
    $openTag = $m.Groups[1].Value
    $closeTag = $m.Groups[3].Value
    @(
      $openTag,
      '              <option value={15}>{trDb("home.timeout_15s")}</option>',
      '              <option value={30}>{trDb("home.timeout_30s")}</option>',
      '              <option value={45}>{trDb("home.timeout_45s")}</option>',
      '              <option value={60}>{trDb("home.timeout_60s")}</option>',
      '              <option value={90}>{trDb("home.timeout_90s")}</option>',
      '              <option value={120}>{trDb("home.timeout_120s")}</option>',
      "            $closeTag"
    ) -join "`n"
  })

  [System.IO.File]::WriteAllText($homePath, $joinedHome + "`n", $utf8NoBom)
  Write-Host "OK - Checkbox LLMs distincts et options timeouts ajoutes dans src/app/page.tsx." -ForegroundColor Green
}

# 3. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green