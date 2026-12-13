$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Centrer proprement la vue login avec PageFooter en dessous (flex-col justify-between)
$raw = $raw.Replace(
  '<main className="relative min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">',
  '<main className="relative min-h-screen bg-slate-950 text-slate-100 flex flex-col justify-between p-6">'
)

# Ajouter un wrapper centré autour de la carte de login si absent
$loginCardMarker = '<div className="relative z-10 w-full max-w-md rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-6 space-y-6">'
if ($raw.Contains($loginCardMarker) -and -not $raw.Contains('<div className="my-auto flex w-full justify-center py-6">')) {
  $raw = $raw.Replace(
    $loginCardMarker,
    '<div className="my-auto flex w-full justify-center py-6">' + "`n          " + $loginCardMarker
  )
  $endAuthMsg = '          {authMessage && ('
  $idxEndAuth = $raw.IndexOf($endAuthMsg)
  if ($idxEndAuth -gt 0) {
    $closeDivIdx = $raw.IndexOf("`n        </div>", $idxEndAuth)
    if ($closeDivIdx -gt 0) {
      $raw = $raw.Insert($closeDivIdx + "`n        </div>".Length, "`n        </div>")
    }
  }
}

# 2. Ajouter autoComplete="current-password" sur l'input password de login
$raw = [regex]::Replace(
  $raw,
  '(<input\b(?![^>]*\bautoComplete\b)[^>]*\btype="password"[^>]*?/>)',
  '$1'.Replace('/>', ' autoComplete="current-password" />')
)

# 3. Inclure le token Bearer dans l'appel /api/debate du module de scoring pour eviter le 401
$oldFetchBlock = @'
      try {
        const res = await fetch("/api/debate", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            action: "evaluate_persuasion",
            topic: params.topicText,
            synthesis: params.synthesisText,
            orchestratorModel: params.orchestratorId,
            participants: params.participantIds,
            prompt,
          }),
        });
'@ -replace "`r`n", "`n"

$newFetchBlock = @'
      try {
        const { data: sessionData } = await supabase.auth.getSession();
        const accessToken = sessionData?.session?.access_token;
        const headers: Record<string, string> = { "Content-Type": "application/json" };
        if (accessToken) headers.Authorization = `Bearer ${accessToken}`;
        const res = await fetch("/api/debate", {
          method: "POST",
          headers,
          body: JSON.stringify({
            action: "evaluate_persuasion",
            topic: params.topicText,
            synthesis: params.synthesisText,
            orchestratorModel: params.orchestratorId,
            participants: params.participantIds,
            prompt,
          }),
        });
'@ -replace "`r`n", "`n"

if ($raw.Contains($oldFetchBlock)) {
  $raw = $raw.Replace($oldFetchBlock, $newFetchBlock)
}

# 4. Brancher tDb(...) sur les titres et options des combos des parametres du debat
$comboReplacements = @{
  '{t.newTopicTitle}'              = '{tDb("arena.new_topic_title", t.newTopicTitle)}'
  '{t.modeLabel}'                  = '{tDb("arena.mode_label", t.modeLabel)}'
  '{t.modeDebate}'                 = '{tDb("arena.mode_debate", t.modeDebate)}'
  '{t.modeDialogue}'               = '{tDb("arena.mode_dialogue", t.modeDialogue)}'
  '{t.topicPlaceholder}'           = '{tDb("arena.topic_placeholder", t.topicPlaceholder)}'
  '{t.participantsLabel}'          = '{tDb("arena.participants_label", t.participantsLabel)}'
  '{t.challengesLabel}'            = '{tDb("arena.challenges_label", t.challengesLabel)}'
  '{t.dialogueTurnsLabel}'         = '{tDb("arena.dialogue_turns_label", t.dialogueTurnsLabel)}'
  '{t.orchestratorTimeoutLabel}'   = '{tDb("arena.orchestrator_timeout_label", t.orchestratorTimeoutLabel)}'
  '{t.participantTimeoutLabel}'    = '{tDb("arena.participant_timeout_label", t.participantTimeoutLabel)}'
  '{t.modelModeLabel}'             = '{tDb("arena.model_mode_label", t.modelModeLabel)}'
  '{t.modelModeAuto}'              = '{tDb("arena.model_mode_auto", t.modelModeAuto)}'
  '{t.modelModeManual}'            = '{tDb("arena.model_mode_manual", t.modelModeManual)}'
  '{t.launchBtn}'                  = '{tDb("arena.launch_btn", t.launchBtn)}'
  '{t.runningBtn}'                 = '{tDb("arena.running_btn", t.runningBtn)}'
  '{t.historyTitle}'               = '{tDb("arena.history_title", t.historyTitle)}'
  '{t.noHistory}'                  = '{tDb("arena.no_history", t.noHistory)}'
}

foreach ($k in $comboReplacements.Keys) {
  $raw = $raw.Replace($k, $comboReplacements[$k])
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Centrage login, autoComplete, auth scoring et combos BDD mis a jour dans src/app/page.tsx." -ForegroundColor Green

# 5. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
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