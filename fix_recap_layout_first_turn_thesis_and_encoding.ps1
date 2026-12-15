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

$eacute = [char]0x00E9
$egrave = [char]0x00E8
$agrave = [char]0x00E0
$icirc = [char]0x00EE
$emDash = [char]0x2014

# Motifs mojibake construits uniquement en code points (aucun caractere special brut dans le script)
$mojibakeEmDash = ([string][char]0x00E2) + ([string][char]0x20AC) + ([string][char]0x2014)
$mojibakeEgrave = ([string][char]0x00C3) + ([string][char]0x00A8)
$mojibakeEacute = ([string][char]0x00C3) + ([string][char]0x00A9)
$mojibakeAgrave = ([string][char]0x00C3) + ([string][char]0x0080)
$mojibakeIcirc  = ([string][char]0x00C3) + ([string][char]0x00AE)

function Repair-Mojibake([string]$text) {
  $out = $text
  $out = $out.Replace($mojibakeEmDash, [string]$emDash)
  $out = $out.Replace($mojibakeEgrave, [string]$egrave)
  $out = $out.Replace($mojibakeEacute, [string]$eacute)
  $out = $out.Replace($mojibakeAgrave, [string]$agrave)
  $out = $out.Replace($mojibakeIcirc,  [string]$icirc)
  return $out
}

$recapTitle = "Configuration de la rencontre"
$recapParticipants = "Participants"
$recapAutoPending = "S${eacute}lection automatique au lancement"
$recapTopic = "Th${egrave}me"
$recapTopicRandom = "Al${eacute}atoire / ${agrave} d${eacute}finir"
$recapOrchestrator = "Orchestrateur"
$recapTurnsLabel = "Prises de parole par participant"
$recapDebateMode = "D${eacute}bat structur${eacute}"

# 1. Mettre a jour l'encart recapitulatif et nettoyer l'encodage dans src/app/page.tsx
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$titleKey = "arena.recap_title"
$titleIdx = $homeRaw.IndexOf($titleKey)
$warnAnchor = "{distinctWarning && ("

if ($titleIdx -ge 0) {
  $divStart = $homeRaw.LastIndexOf('<div className="mb-3 rounded-lg border border-indigo-800/50', $titleIdx)
  $divEnd = $homeRaw.IndexOf($warnAnchor, $titleIdx)
  if ($divStart -ge 0 -and $divEnd -gt $divStart) {
    $formattedRecapCard = @"
<div className="mb-3 rounded-lg border border-indigo-800/50 bg-indigo-950/30 px-4 py-3 text-xs text-slate-200 space-y-1.5">
                  <div className="font-semibold text-indigo-300">
                    {tDb("arena.recap_title", "$recapTitle")}
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_participants", "$recapParticipants")} : </span>
                    <span className="font-medium text-slate-100">
                      {(lockedSessionParticipantsRef.current.length > 0
                        ? lockedSessionParticipantsRef.current
                        : []
                      ).join(", ") || tDb("arena.recap_auto_pending", "$recapAutoPending")}
                    </span>
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_topic", "$recapTopic")} : </span>
                    <span className="font-medium text-slate-100">
                      {(typeof topic === "string" && topic.trim()) ? topic.trim() : tDb("arena.recap_topic_random", "$recapTopicRandom")}
                    </span>
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_orchestrator", "$recapOrchestrator")} : </span>
                    <span className="font-medium text-slate-100">
                      {lockedSessionOrchestratorRef.current || orchestratorModelUsed || tDb("arena.orch_mode_auto", "Automatique (dynamique)")}
                    </span>
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_turns_label", "$recapTurnsLabel")} : </span>
                    <span className="font-medium text-slate-100">
                      {mode === "dialogue"
                        ? (typeof dialogueTurns === "number" ? `${dialogueTurns}` : "Duel")
                        : tDb("arena.recap_debate_mode", "$recapDebateMode")}
                    </span>
                  </div>
                </div>
                {distinctWarning && (
"@
    $homeRaw = $homeRaw.Substring(0, $divStart) + $formattedRecapCard + $homeRaw.Substring($divEnd + $warnAnchor.Length)
  }
}

$homeRaw = Repair-Mojibake $homeRaw
[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (encart lisible, traduit et encodage nettoye)." -ForegroundColor Green

# 2. Faire en sorte que la 1re intervention de chaque participant expose sa these avant d'attaquer dans route.ts
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldDialogueRules = @'
RULES FOR DIALOGUE PROGRESSION:
1. Never repeat your earlier wording or restate points you already made; advance the argument with a new angle, distinction, or implication.
2. Directly address the opponent's latest counter-arguments rather than talking past them.
3. STRICT CONSTRAINT: Reply in AT MOST 2 SHORT SENTENCES. Direct, incisive, conversational, no bullet points or preambles.`;
'@ -replace "`r`n", "`n"

$newDialogueRules = @'
${ownPriorArgs.length === 0
  ? "FIRST TURN RULE: Present your own core thesis and main argument clearly and constructively first; do NOT open with an attack on the opponent yet."
  : "DIALOGUE PROGRESSION RULES:\n1. Never repeat your earlier wording or restate points you already made; advance the argument with a new angle, distinction, or implication.\n2. Directly address the opponent's latest counter-arguments rather than talking past them."}
STRICT CONSTRAINT: Reply in AT MOST 2 SHORT SENTENCES. Direct, incisive, conversational, no bullet points or preambles.`;
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($oldDialogueRules)) {
  $routeRaw = $routeRaw.Replace($oldDialogueRules, $newDialogueRules)
}

$oldTurn1Line = '      const sys = `${langRule}\n${emphasisRule}\nYou are ${p.label} (${p.role}). ${p.angle}\nWrite a clear, structured initial position (3-4 short paragraphs) in ${langName}.`;'
$newTurn1Line = '      const sys = `${langRule}\nYou are ${p.label} (${p.role}). ${p.angle}\nFIRST TURN RULE: Present your own thesis and core arguments clearly and constructively first (3-4 short paragraphs) in ${langName}, before engaging in sharp attacks in subsequent turns.`;'
if ($routeRaw.Contains($oldTurn1Line)) {
  $routeRaw = $routeRaw.Replace($oldTurn1Line, $newTurn1Line)
}

$routeRaw = Repair-Mojibake $routeRaw
[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour (1er tour = presentation de these)." -ForegroundColor Green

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