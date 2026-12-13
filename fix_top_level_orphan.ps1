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

$startTag = "// === SCORING_MODULE_START ==="
$endTag = "// === SCORING_MODULE_END ==="

# Extraire le bloc balise s'il existe
$validModule = ""
$sIdx = $raw.IndexOf($startTag)
$eIdx = if ($sIdx -ge 0) { $raw.IndexOf($endTag, $sIdx) } else { -1 }
if ($sIdx -ge 0 -and $eIdx -gt $sIdx) {
  $modLineStart = $raw.LastIndexOf("`n", $sIdx)
  if ($modLineStart -lt 0) { $modLineStart = 0 } else { $modLineStart = $modLineStart + 1 }
  $modLineEnd = $raw.IndexOf("`n", $eIdx)
  if ($modLineEnd -lt 0) { $modLineEnd = $raw.Length } else { $modLineEnd = $modLineEnd + 1 }
  $validModule = $raw.Substring($modLineStart, $modLineEnd - $modLineStart).TrimEnd()
  $raw = $raw.Remove($modLineStart, $modLineEnd - $modLineStart)
}

# Supprimer tout fragment orphelin de l'ancien trigger ("if (isRunning) return;" ou "if (!synthesisText || participantIds.length === 0)")
$orphanPatterns = @(
  '(?ms)^[ \t]*\}\s*\r?\n[ \t]*if \(isRunning\) return;[\s\S]*?void finalizeDebatePersuasionScoring\(\{[\s\S]*?\n[ \t]*\}\);\s*\n[ \t]*\}\);\s*\r?\n?',
  '(?ms)^[ \t]*if \(isRunning\) return;[\s\S]*?void finalizeDebatePersuasionScoring\(\{[\s\S]*?\n[ \t]*\}\);\s*\n[ \t]*\}\);\s*\r?\n?',
  '(?ms)^[ \t]*if \(!synthesisText \|\| participantIds\.length === 0\)[\s\S]*?void finalizeDebatePersuasionScoring\(\{[\s\S]*?\n[ \t]*\}\);\s*\n[ \t]*\}\);\s*\r?\n?'
)
foreach ($pat in $orphanPatterns) {
  $raw = [regex]::Replace($raw, $pat, "`n")
}

# Supprimer aussi d'eventuelles declarations orphelines de finalizeDebatePersuasionScoring / lastPersuasionScores
$raw = [regex]::Replace(
  $raw,
  '(?m)^[ \t]*const \[lastPersuasionScores, setLastPersuasionScores\][^\r\n]*\r?\n[ \t]*const \[scoringStatus, setScoringStatus\][^\r\n]*\r?\n[ \t]*const scoredSessionRef = useRef[^\r\n]*\r?\n',
  ""
)

# Re-inserer le module propre juste avant le dernier "  return ("
if ($validModule.Length -gt 0) {
  $insertIdx = $raw.LastIndexOf("`n  return (")
  if ($insertIdx -lt 0) { $insertIdx = $raw.LastIndexOf("  return (") }
  if ($insertIdx -lt 0) {
    throw "Point d'insertion '  return (' introuvable dans src/app/page.tsx"
  }
  $raw = $raw.Insert($insertIdx, "`n" + $validModule + "`n`n")
}

# Verifier qu'il n'y a plus de "if (isRunning) return;" orphelin
$remaining = ([regex]::Matches($raw, 'if \(isRunning\) return;')).Count
if ($remaining -gt 1) {
  Write-Host ("Attention : {0} occurrences de 'if (isRunning) return;' detectees." -f $remaining) -ForegroundColor Yellow
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Fragments orphelins hors fonction supprimes dans src/app/page.tsx." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green