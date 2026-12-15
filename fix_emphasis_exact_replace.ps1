$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$emDash = [char]0x2014
$eacute = [char]0x00E9
$egrave = [char]0x00E8
$laquo = [char]0x00AB
$raquo = [char]0x00BB

$opt5 = "5 $emDash ${Eacute}quilibr${eacute} et direct"
$opt7 = "7 $emDash Tranchant ($laquo Votre point de vue sugg${egrave}re que... et donc... $raquo)"
$opt8 = "8 $emDash Incisif ($laquo Cet argument ne tient pas la route, car... $raquo)"

function Replace-OptionCall([string]$src, [string]$optKey, [string]$newLabel) {
  $marker = 'tDb("' + $optKey + '"'
  $idx = $src.IndexOf($marker)
  if ($idx -lt 0) {
    return $src
  }
  $closeTag = "</option>"
  $endIdx = $src.IndexOf($closeTag, $idx)
  if ($endIdx -lt 0) {
    return $src
  }
  $replacement = 'tDb("' + $optKey + '", "' + $newLabel + '")}'
  $before = $src.Substring(0, $idx)
  $after = $src.Substring($endIdx)
  return ($before + $replacement + $after)
}

$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$homeRaw = Replace-OptionCall $homeRaw "arena.emphasis_opt_5" $opt5
$homeRaw = Replace-OptionCall $homeRaw "arena.emphasis_opt_7" $opt7
$homeRaw = Replace-OptionCall $homeRaw "arena.emphasis_opt_8" $opt8

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Options 5, 7 et 8 remplacees proprement dans src/app/page.tsx." -ForegroundColor Green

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