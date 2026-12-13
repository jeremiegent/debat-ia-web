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

# Sauvegarde de securite avant modification
Copy-Item -Path $homePath -Destination ($homePath + ".bak") -Force

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$lines = @($raw -split "`n")
$cleaned = New-Object System.Collections.Generic.List[string]

$inValidModule = $false
$skippingOrphan = $false
$braceDepth = 0
$removedLines = 0

for ($i = 0; $i -lt $lines.Count; $i++) {
  $line = $lines[$i]
  $trimmed = $line.Trim()

  if ($trimmed -eq "// === SCORING_MODULE_START ===") {
    $inValidModule = $true
    $cleaned.Add($line)
    continue
  }
  if ($trimmed -eq "// === SCORING_MODULE_END ===") {
    $inValidModule = $false
    $cleaned.Add($line)
    continue
  }

  if (-not $inValidModule -and -not $skippingOrphan) {
    $nextTrimmed = if ($i + 1 -lt $lines.Count) { $lines[$i + 1].Trim() } else { "" }
    $isOrphanStart =
      ($trimmed -eq "if (isRunning) return;") -or
      ($trimmed -eq "if (!synthesisText || participantIds.length === 0) {") -or
      ($trimmed -eq ") {" -and $nextTrimmed.StartsWith("if (!params.sessionKey"))

    if ($isOrphanStart) {
      $skippingOrphan = $true
      $braceDepth = ([regex]::Matches($line, "\{")).Count - ([regex]::Matches($line, "\}")).Count
      $removedLines++
      continue
    }
  }

  if ($skippingOrphan) {
    $removedLines++
    $braceDepth += ([regex]::Matches($line, "\{")).Count - ([regex]::Matches($line, "\}")).Count
    if ($braceDepth -le 0 -and ($trimmed.EndsWith("}") -or $trimmed.EndsWith("});"))) {
      $skippingOrphan = $false
    }
    continue
  }

  $cleaned.Add($line)
}

$newContent = ($cleaned -join "`n").TrimEnd() + "`n"
[System.IO.File]::WriteAllText($homePath, $newContent, $utf8NoBom)
Write-Host ("OK - Sauvegarde page.tsx.bak creee et {0} ligne(s) orpheline(s) supprimee(s)." -f $removedLines) -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green