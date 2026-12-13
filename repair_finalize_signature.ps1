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

# Cas typique : scoredSessionRef suivi d'une ligne orpheline ") {" avant "if (!params.sessionKey"
$brokenPattern = '(const scoredSessionRef = useRef<string>\(""[^)]*\);\s*\n+)\s*\)\s*\{\s*\n(\s*if \(!params\.sessionKey)'
if ([regex]::IsMatch($raw, $brokenPattern)) {
  $fixedHead = @'
$1
  async function finalizeDebatePersuasionScoring(params: {
    sessionKey: string;
    topicText: string;
    synthesisText: string;
    participantIds: string[];
    orchestratorId: string;
    modeValue: "debate" | "duel" | "multi_duel";
    distinctOnly: boolean;
  }) {
$2
'@ -replace "`r`n", "`n"
  $raw = [regex]::Replace($raw, $brokenPattern, $fixedHead, 1)
  Write-Host "OK - Signature de finalizeDebatePersuasionScoring restauree avant 'if (!params.sessionKey'." -ForegroundColor Green
} else {
  # Repli : remplacer toute ligne isolée ") {" juste avant "if (!params.sessionKey"
  $altPattern = '\n\s*\)\s*\{\s*\n(\s*if \(!params\.sessionKey)'
  if ([regex]::IsMatch($raw, $altPattern)) {
    $altReplace = @'

  async function finalizeDebatePersuasionScoring(params: {
    sessionKey: string;
    topicText: string;
    synthesisText: string;
    participantIds: string[];
    orchestratorId: string;
    modeValue: "debate" | "duel" | "multi_duel";
    distinctOnly: boolean;
  }) {
$1
'@ -replace "`r`n", "`n"
    $raw = [regex]::Replace($raw, $altPattern, $altReplace, 1)
    Write-Host "OK - Ligne ') {' orpheline remplacee par la signature complete de finalizeDebatePersuasionScoring." -ForegroundColor Green
  } else {
    Write-Host "INFO - Motif ') {' non detecte, verification des lignes autour de 2041..." -ForegroundColor Yellow
    $arr = $raw -split "`n"
    for ($i = [Math]::Max(0, 2035); $i -lt [Math]::Min($arr.Count, 2050); $i++) {
      Write-Host ("  {0}: {1}" -f ($i + 1), $arr[$i])
    }
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green