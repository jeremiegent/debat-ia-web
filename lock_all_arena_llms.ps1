$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

foreach ($p in @($homePath, $routePath)) {
  if (-not (Test-Path $p)) {
    throw "Fichier introuvable : $p"
  }
}

# 1. Verrouiller les modeles de participants et de l'orchestrateur sur TOUTE la session (debat + duel) dans src/app/page.tsx
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$lockedStatesAnchor = @'
  const [lockedDuelOrchestrator, setLockedDuelOrchestrator] = useState<string | null>(null);
  const [lockedDuelParticipants, setLockedDuelParticipants] = useState<string[]>([]);
'@ -replace "`r`n", "`n"

$sessionLockedStates = @'
  const [lockedSessionOrchestrator, setLockedSessionOrchestrator] = useState<string | null>(null);
  const [lockedSessionParticipants, setLockedSessionParticipants] = useState<string[]>([]);
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($lockedStatesAnchor)) {
  $homeRaw = $homeRaw.Replace($lockedStatesAnchor, $sessionLockedStates)
} elseif (-not $homeRaw.Contains("lockedSessionOrchestrator")) {
  $homeRaw = $homeRaw.Replace(
    '  const [orchestratorModelUsed, setOrchestratorModelUsed] = useState<string | null>(null);',
    '  const [orchestratorModelUsed, setOrchestratorModelUsed] = useState<string | null>(null);' + "`n" + $sessionLockedStates
  )
}

# Reinitialisation au debut d'une session
$homeRaw = $homeRaw.Replace("    setLockedDuelOrchestrator(null);", "    setLockedSessionOrchestrator(null);")
$homeRaw = $homeRaw.Replace("    setLockedDuelParticipants([]);", "    setLockedSessionParticipants([]);")

# Capture au framing
$homeRaw = $homeRaw.Replace(
  '        if (mode === "dialogue") {`n          setLockedDuelOrchestrator((prev) => prev || lockedOrch);`n        }',
  '        setLockedSessionOrchestrator((prev) => prev || lockedOrch);'
)
$homeRaw = $homeRaw.Replace(
  '      if (Array.isArray(framingRes.duelParticipantModels) && framingRes.duelParticipantModels.length > 0 && mode === "dialogue") {',
  '      if (Array.isArray(framingRes.sessionParticipantModels) && framingRes.sessionParticipantModels.length > 0) {'
)
$homeRaw = $homeRaw.Replace(
  '        const cleanParts = framingRes.duelParticipantModels.filter((m: unknown): m is string => typeof m === "string" && m.trim().length > 0);',
  '        const cleanParts = framingRes.sessionParticipantModels.filter((m: unknown): m is string => typeof m === "string" && m.trim().length > 0);'
)
$homeRaw = $homeRaw.Replace("          setLockedDuelParticipants((prev) => (prev.length > 0 ? prev : cleanParts));", "          setLockedSessionParticipants((prev) => (prev.length > 0 ? prev : cleanParts));")

# Verrouillage dans dialogue_reply
$homeRaw = $homeRaw.Replace("              setLockedDuelParticipants((prev) => {", "              setLockedSessionParticipants((prev) => {")

# Verrouillage dans participant_turn1
$turn1SetAnchor = "                      turn1: res.text,"
$turn1LockBlock = @'
                      turn1: res.text,
'@ -replace "`r`n", "`n"
$turn1AfterSetAnchor = @'
                  : c
              )
            );
            return {
              index: card.index,
              label: res.label,
              modelUsed: res.modelUsed as string,
              text: res.text as string,
            };
'@ -replace "`r`n", "`n"
$turn1AfterSetWithLock = @'
                  : c
              )
            );
            if (typeof res.modelUsed === "string" && res.modelUsed.trim()) {
              setLockedSessionParticipants((prev) => {
                const next = [...prev];
                next[card.index] = next[card.index] || res.modelUsed.trim();
                return next;
              });
            }
            return {
              index: card.index,
              label: res.label,
              modelUsed: res.modelUsed as string,
              text: res.text as string,
            };
'@ -replace "`r`n", "`n"
if ($homeRaw.Contains($turn1AfterSetAnchor) -and -not $homeRaw.Contains("next[card.index] = next[card.index]")) {
  $homeRaw = $homeRaw.Replace($turn1AfterSetAnchor, $turn1AfterSetWithLock)
}

# Envoi systematique de lockedOrchestratorModel et lockedParticipantModels dans callStep (debat + duel)
$homeRaw = $homeRaw.Replace(
  '        lockedOrchestratorModel: mode === "dialogue" ? lockedDuelOrchestrator : null,',
  '        lockedOrchestratorModel: lockedSessionOrchestrator,'
)
$homeRaw = $homeRaw.Replace(
  '        lockedParticipantModels: mode === "dialogue" ? lockedDuelParticipants : null,',
  '        lockedParticipantModels: lockedSessionParticipants,'
)

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (verrouillage global debat + duel)." -ForegroundColor Green

# 2. Respecter lockedOrchestratorModel et lockedParticipantModels dans src/app/api/debate/route.ts pour debat et duel
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$routeRaw = $routeRaw.Replace(
  '      isDialogueMode && Array.isArray(lockedParticipantModels) && lockedParticipantModels.length > 0',
  '      Array.isArray(lockedParticipantModels) && lockedParticipantModels.length > 0'
)

$routeRaw = $routeRaw.Replace(
  '      if (isDialogueMode && typeof lockedOrchestratorModel === "string" && lockedOrchestratorModel.trim().length > 0) {',
  '      if (typeof lockedOrchestratorModel === "string" && lockedOrchestratorModel.trim().length > 0) {'
)

$routeRaw = $routeRaw.Replace(
  '        duelParticipantModels: isDialogueMode ? finalParticipantModels : undefined,',
  '        sessionParticipantModels: finalParticipantModels,'
)

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour (verrouillage global debat + duel)." -ForegroundColor Green

# 3. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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