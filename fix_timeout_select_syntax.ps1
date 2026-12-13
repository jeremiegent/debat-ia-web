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

$homePath = $pages["home"]
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$timeoutOptions = @(
  '                      <option value={15000}>{trDb("home.timeout_15s")}</option>',
  '                      <option value={30000}>{trDb("home.timeout_30s")}</option>',
  '                      <option value={45000}>{trDb("home.timeout_45s")}</option>',
  '                      <option value={60000}>{trDb("home.timeout_60s")}</option>',
  '                      <option value={90000}>{trDb("home.timeout_90s")}</option>',
  '                      <option value={120000}>{trDb("home.timeout_120s")}</option>'
) -join "`n"

# Reparer #orchTimeout
$orchPattern = '<select\s+id="orchTimeout"[\s\S]*?</select>'
if ([regex]::IsMatch($raw, $orchPattern)) {
  $fixedOrch = @(
    '<select',
    '                      id="orchTimeout"',
    '                      value={orchestratorTimeoutMs}',
    '                      onChange={(e) => setOrchestratorTimeoutMs(Number(e.target.value))}',
    '                      disabled={running}',
    '                    >',
    $timeoutOptions,
    '                    </select>'
  ) -join "`n"
  $raw = [regex]::Replace($raw, $orchPattern, $fixedOrch, 1)
}

# Reparer #partTimeout
$partPattern = '<select\s+id="partTimeout"[\s\S]*?</select>'
if ([regex]::IsMatch($raw, $partPattern)) {
  $fixedPart = @(
    '<select',
    '                      id="partTimeout"',
    '                      value={participantTimeoutMs}',
    '                      onChange={(e) => setParticipantTimeoutMs(Number(e.target.value))}',
    '                      disabled={running}',
    '                    >',
    $timeoutOptions,
    '                    </select>'
  ) -join "`n"
  $raw = [regex]::Replace($raw, $partPattern, $fixedPart, 1)
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - #orchTimeout et #partTimeout repares proprement dans src/app/page.tsx." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green