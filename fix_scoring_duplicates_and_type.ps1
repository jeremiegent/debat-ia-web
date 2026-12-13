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

# Afficher les occurences de "async function " pour reperer d'eventuels doublons
$fnMatches = [regex]::Matches($raw, '(?m)^[ \t]*(?:export\s+)?async\s+function\s+([a-zA-Z0-9_]+)')
$linesArr = $raw -split "`n"
foreach ($fm in $fnMatches) {
  $charPos = $fm.Index
  $lineNum = ($raw.Substring(0, $charPos) -split "`n").Count
  Write-Host ("Fonction '{0}' ligne {1}" -f $fm.Groups[1].Value, $lineNum) -ForegroundColor Cyan
}

# Supprimer la deuxieme occurrence de "async function finalizeDebatePersuasionScoring" si presente deux fois
$firstIdx = $raw.IndexOf("  async function finalizeDebatePersuasionScoring(")
$secondIdx = if ($firstIdx -ge 0) { $raw.IndexOf("  async function finalizeDebatePersuasionScoring(", $firstIdx + 10) } else { -1 }
if ($secondIdx -gt 0) {
  # Trouver la fin du bloc async function finalizeDebatePersuasionScoring en comptant les accolades
  $braceStart = $raw.IndexOf("{", $secondIdx)
  if ($braceStart -gt 0) {
    $depth = 0
    $endPos = -1
    for ($i = $braceStart; $i -lt $raw.Length; $i++) {
      $ch = $raw[$i]
      if ($ch -eq "{") { $depth++ }
      elseif ($ch -eq "}") {
        $depth--
        if ($depth -eq 0) {
          $endPos = $i
          break
        }
      }
    }
    if ($endPos -gt $braceStart) {
      # Remonter au debut de la ligne de $secondIdx
      $lineStart = $raw.LastIndexOf("`n", $secondIdx)
      if ($lineStart -lt 0) { $lineStart = 0 } else { $lineStart++ }
      $afterEnd = $endPos + 1
      if ($afterEnd -lt $raw.Length -and $raw[$afterEnd] -eq "`n") { $afterEnd++ }
      $raw = $raw.Remove($lineStart, $afterEnd - $lineStart)
      Write-Host "OK - Doublon de finalizeDebatePersuasionScoring supprime." -ForegroundColor Green
    }
  }
}

# Corriger l'erreur TS2322 sur modeValue (ArenaMode)
if ($raw.Contains("arenaMode")) {
  $raw = [regex]::Replace(
    $raw,
    'modeValue:\s*typeof\s+mode\s*===\s*"string"\s*\?\s*mode\s*:\s*"debate"',
    'modeValue: arenaMode'
  )
} else {
  $raw = [regex]::Replace(
    $raw,
    'modeValue:\s*typeof\s+mode\s*===\s*"string"\s*\?\s*mode\s*:\s*"debate"',
    'modeValue: (typeof mode === "string" && (mode === "debate" || mode === "duel" || mode === "multi_duel") ? mode : "debate")'
  )
}
$raw = [regex]::Replace(
  $raw,
  'modeValue:\s*typeof\s+mode\s*===\s*"string"\s*\?\s*mode\s*:\s*"debate"',
  'modeValue: "debate"'
)

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green