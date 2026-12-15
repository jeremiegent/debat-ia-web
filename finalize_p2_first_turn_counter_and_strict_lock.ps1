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

function Decode-Utf8Base64([string]$b64) {
  $bytes = [System.Convert]::FromBase64String($b64)
  return [System.Text.Encoding]::UTF8.GetString($bytes)
}

# 1. Verrouillage strict par index dans src/app/page.tsx
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldLockGuard = Decode-Utf8Base64 "ICAgICAgICAgICAgICBpZiAoIWxvY2tlZFNlc3Npb25QYXJ0aWNpcGFudHNSZWYuY3VycmVudFtwSWR4XSkgewogICAgICAgICAgICAgICAgbG9ja2VkU2Vzc2lvbk5hcmUgPSBudWxsOwogICAgICAgICAgICAgICAgbG9ja2VkU2Vzc2lvbk5hcmUgPSBsY3JvcyhjbGVhbk1vZGVsKTsKICAgICAgICAgICAgICB9"
$oldLockGuardExact = @'
              if (!lockedSessionParticipantsRef.current[pIdx]) {
                lockedSessionParticipantsRef.current[pIdx] = cleanModel;
              }
'@ -replace "`r`n", "`n"

$newLockGuardExact = @'
              if (!lockedSessionParticipantsRef.current[pIdx]) {
                lockedSessionParticipantsRef.current[pIdx] = cleanModel;
              } else {
                cleanModel = lockedSessionParticipantsRef.current[pIdx];
              }
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($oldLockGuardExact) -and -not $homeRaw.Contains("cleanModel = lockedSessionParticipantsRef.current[pIdx];")) {
  $homeRaw = $homeRaw.Replace($oldLockGuardExact, $newLockGuardExact)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour." -ForegroundColor Green

# 2. P1 expose sa these au 1er tour, P2 contre-attaque des son 1er tour dans src/app/api/debate/route.ts
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldRuleB64 = "JHtvd25QcmlvckFyZ3MubGVuZ3RoID09PSAwCj8gIkZJUlNUIFRVUk4gUlVMRTogUHJlc2VudCB5b3VyIG93biBjb3JlIHRoZXNpcyBhbmQgbWFpbiBhcmd1bWVudCBjbGVhcmx5IGFuZCBjb25zdHJ1Y3RpdmVseSBmaXJzdDsgZG8gTk9UIG9wZW4gd2l0aCBhbiBhdHRhY2sgb24gdGhlIG9wcG9uZW50IHlldC4iCiAgOiAiRElBTE9HVUUgUFJPR1JFU1NJT04gUlVMRVM6XG4xLiBOZXZlciByZXBlYXQgeW91ciBlYXJsaWVyIHdvcmRpbmcgb3IgcmVzdGF0ZSBwb2ludHMgeW91IGFscmVhZHkgbWFkZTsgYWR2YW5jZSB0aGUgYXJndW1lbnQgd2l0aCBhIG5ldyBhbmdsZSwgZGlzdGluY3Rpb24sIG9yIGltcGxpY2F0aW9uLlxuMi4gRGlyZWN0bHkgYWRkcmVzcyB0aGUgb3Bwb25lbnQncyBsYXRlcmF0ZS1hcmd1bWVudHMgcmF0aGVyIHRoYW4gdGFsa2luZyBwYXN0IHRoZW0uIn0="
$oldRulePlain = '${ownPriorArgs.length === 0' + "`n" +
  '? "FIRST TURN RULE: Present your own core thesis and main argument clearly and constructively first; do NOT open with an attack on the opponent yet."' + "`n" +
  '  : "DIALOGUE PROGRESSION RULES:\n1. Never repeat your earlier wording or restate points you already made; advance the argument with a new angle, distinction, or implication.\n2. Directly address the opponent''s latest counter-arguments rather than talking past them."}'

$newRulePlain = '${ownPriorArgs.length === 0 && idx === 0' + "`n" +
  '? "FIRST TURN RULE (OPENING SPEAKER): Present your own core thesis and main argument clearly and constructively first; do NOT open with an attack on the opponent yet."' + "`n" +
  '  : ownPriorArgs.length === 0 && idx > 0' + "`n" +
  '  ? "FIRST TURN RULE (CHALLENGER): State your own position briefly and directly counter-attack the opening speaker''s thesis from your perspective."' + "`n" +
  '  : "DIALOGUE PROGRESSION RULES:\n1. Never repeat your earlier wording or restate points you already made; advance the argument with a new angle, distinction, or implication.\n2. Directly address the opponent''s latest counter-arguments rather than talking past them."}'

if ($routeRaw.Contains($oldRulePlain)) {
  $routeRaw = $routeRaw.Replace($oldRulePlain, $newRulePlain)
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour." -ForegroundColor Green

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