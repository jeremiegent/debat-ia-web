$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$startMarker = '{/* RECAP_CARD_START */}'
$endMarker = '{/* RECAP_CARD_END */}'

# Si les marqueurs n'existent pas encore, cibler autour de arena.recap_title
$titleKey = 'arena.recap_title'
$titleIdx = $homeRaw.IndexOf($titleKey)
if ($titleIdx -lt 0) {
  throw "Bloc arena.recap_title introuvable dans src/app/page.tsx"
}

$divStart = $homeRaw.LastIndexOf('<div className="mb-3 rounded-lg border border-indigo-800/50', $titleIdx)
$warnAnchor = '{distinctWarning && ('
$divEnd = $homeRaw.IndexOf($warnAnchor, $titleIdx)

if ($divStart -lt 0 -or $divEnd -lt 0) {
  throw "Bornes du bloc recapitulatif introuvables dans src/app/page.tsx"
}

$safeRecapCard = @'
<div className="mb-3 rounded-lg border border-indigo-800/50 bg-indigo-950/30 px-3.5 py-2.5 text-xs text-slate-200 space-y-1">
                  <div className="font-medium text-indigo-300">
                    {tDb("arena.recap_title", "Configuration de la rencontre")}
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_participants", "Participants")} : </span>
                    <span className="font-medium">
                      {(lockedSessionParticipantsRef.current.length > 0
                        ? lockedSessionParticipantsRef.current
                        : []
                      ).join(", ") || tDb("arena.recap_auto_pending", "Sélection automatique au lancement")}
                    </span>
                    {" — "}
                    <span className="text-slate-400">{tDb("arena.recap_topic", "Thème")} : </span>
                    <span className="font-medium">{(typeof topic === "string" && topic.trim()) ? topic.trim() : tDb("arena.recap_topic_random", "Aléatoire / à définir")}</span>
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_orchestrator", "Orchestrateur")} : </span>
                    <span className="font-medium">
                      {lockedSessionOrchestratorRef.current || orchestratorModelUsed || tDb("arena.orch_mode_auto", "Automatique (dynamique)")}
                    </span>
                    {" — "}
                    <span className="text-slate-400">
                      {tDb("arena.recap_turns_mode", "Mode")} : {mode === "dialogue" ? (typeof dialogueTurns === "number" ? `${dialogueTurns} tours` : "Duel multi-tours") : "Débat structuré"}
                    </span>
                  </div>
                </div>
                {distinctWarning && (
'@ -replace "`r`n", "`n"

$before = $homeRaw.Substring(0, $divStart)
$after = $homeRaw.Substring($divEnd + $warnAnchor.Length)
$homeRaw = $before + $safeRecapCard + $after

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Bloc recapitulatif corrige dans src/app/page.tsx." -ForegroundColor Green

# Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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
    $line = '  "' + $key + '": "' + (Format-BerlinDateTime $lw) + '",'
    $tsLines += $line
  } else {
    $line = '  "' + $key + '": "",'
    $tsLines += $line
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green