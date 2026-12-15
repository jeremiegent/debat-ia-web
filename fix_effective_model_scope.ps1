$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$lines = $homeRaw -split "`n", -1
$updatedLines = New-Object System.Collections.Generic.List[string]
$fixedCount = 0

for ($i = 0; $i -lt $lines.Count; $i++) {
  $line = $lines[$i]

  if ($line -match '^(\s*)const effectiveModel\s*=\s*lockedSessionParticipantsRef\.current\[pIdx\]\s*\|\|\s*cleanModel\s*;\s*$') {
    $indent = $matches[1]
    $updatedLines.Add($indent + "const effectiveModel = lockedSessionParticipantsRef.current[pIdx] || cleanModel;")
    $fixedCount++
    continue
  }

  if ($line -match '^(\s*)setLockedSessionParticipants\(\(prev:\s*string\[\]\)\s*=>\s*\{\s*$') {
    $indent = $matches[1]
    $prevLine = if ($updatedLines.Count -gt 0) { $updatedLines[$updatedLines.Count - 1] } else { "" }
    if ($prevLine -notmatch 'const effectiveModel\s*=') {
      $updatedLines.Add($indent + "const effectiveModel = lockedSessionParticipantsRef.current[pIdx] || cleanModel;")
      $fixedCount++
    }
    $updatedLines.Add($line)
    continue
  }

  if ($line -match '^(\s*)next\[pIdx\]\s*=\s*typeof effectiveModel !== "undefined"\s*\?\s*effectiveModel\s*:\s*cleanModel\s*;\s*$') {
    $indent = $matches[1]
    $updatedLines.Add($indent + "next[pIdx] = effectiveModel;")
    $fixedCount++
    continue
  }

  $updatedLines.Add($line)
}

$fixedHome = ($updatedLines -join "`n").TrimEnd() + "`n"
[System.IO.File]::WriteAllText($homePath, $fixedHome, $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour ($fixedCount ajustement(s) sur effectiveModel)." -ForegroundColor Green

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