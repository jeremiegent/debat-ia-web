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
$bakPath = $homePath + ".bak"

$sourceCandidate = $homePath
if ((Test-Path $bakPath)) {
  $bakRaw = ([System.IO.File]::ReadAllText($bakPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  if ($bakRaw -match 'export\s+(default\s+)?function\s+[A-Za-z0-9_]+\s*\(') {
    Copy-Item -Path $bakPath -Destination $homePath -Force
    Write-Host "OK - src/app/page.tsx restaure depuis page.tsx.bak." -ForegroundColor Green
  } else {
    Write-Host "INFO - page.tsx.bak ne contient pas de declaration 'export function', conservation de src/app/page.tsx." -ForegroundColor Yellow
  }
}

$raw = ([System.IO.File]::ReadAllText($sourceCandidate, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# Supprimer les blocs useEffect tronques finissant sur 'if (typeof window !== "undefined") {\n  });'
$raw = [regex]::Replace(
  $raw,
  '(?ms)^[ \t]*useEffect\(\(\) => \{[\s\S]*?if \(typeof window !== "undefined"\) \{\s*\n[ \t]*\}\);\s*\n?',
  ""
)

# Supprimer les doublons eventuels de SCORING_MODULE
$startTag = "// === SCORING_MODULE_START ==="
$endTag = "// === SCORING_MODULE_END ==="
$firstStart = $raw.IndexOf($startTag)
if ($firstStart -ge 0) {
  $firstEnd = $raw.IndexOf($endTag, $firstStart)
  if ($firstEnd -gt $firstStart) {
    $endLineBreak = $raw.IndexOf("`n", $firstEnd)
    $blockEnd = if ($endLineBreak -ge 0) { $endLineBreak + 1 } else { $raw.Length }
    $lineStart = $raw.LastIndexOf("`n", $firstStart)
    $blockStart = if ($lineStart -ge 0) { $lineStart + 1 } else { 0 }
    $moduleText = $raw.Substring($blockStart, $blockEnd - $blockStart).TrimEnd()

    # Retirer toute occurrence supplementaire du module
    $rest = $raw.Remove($blockStart, $blockEnd - $blockStart)
    while ($rest.Contains($startTag)) {
      $s2 = $rest.IndexOf($startTag)
      $e2 = $rest.IndexOf($endTag, $s2)
      if ($e2 -lt 0) { break }
      $nl2 = $rest.IndexOf("`n", $e2)
      $bEnd2 = if ($nl2 -ge 0) { $nl2 + 1 } else { $rest.Length }
      $ls2 = $rest.LastIndexOf("`n", $s2)
      $bStart2 = if ($ls2 -ge 0) { $ls2 + 1 } else { 0 }
      $rest = $rest.Remove($bStart2, $bEnd2 - $bStart2)
    }

    $lastReturnIdx = $rest.LastIndexOf("`n  return (")
    if ($lastReturnIdx -ge 0) {
      $raw = $rest.Insert($lastReturnIdx, "`n" + $moduleText + "`n`n")
    } else {
      $raw = $rest
    }
  }
}

$hasExportFn = [regex]::IsMatch($raw, 'export\s+(default\s+)?function\s+[A-Za-z0-9_]+\s*\(')
Write-Host ("Diagnostic export function present : {0}" -f $hasExportFn) -ForegroundColor Cyan

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green