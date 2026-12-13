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
$linesArr = $raw -split "`n"

foreach ($targetLine in @(1943, 2042)) {
  $idx = $targetLine - 1
  if ($idx -ge 0 -and $idx -lt $linesArr.Count) {
    Write-Host ("--- Ligne {0} : {1}" -f $targetLine, $linesArr[$idx]) -ForegroundColor Cyan
  }
}

function Remove-FunctionAtLine([string]$content, [int]$approxLine) {
  $arr = $content -split "`n"
  $startLineIdx = -1
  $minIdx = [Math]::Max(0, $approxLine - 5)
  $maxIdx = [Math]::Min($arr.Count - 1, $approxLine + 5)
  for ($i = $minIdx; $i -le $maxIdx; $i++) {
    if ($arr[$i] -match '^\s*(?:export\s+)?(?:async\s+)?function\s+([a-zA-Z0-9_]+)\s*\(') {
      $startLineIdx = $i
      break
    }
  }
  if ($startLineIdx -lt 0) {
    return @{ text = $content; removed = $false; name = "" }
  }

  $fnName = [regex]::Match($arr[$startLineIdx], 'function\s+([a-zA-Z0-9_]+)').Groups[1].Value

  # Calculer l'offset caractere de $startLineIdx
  $charStart = 0
  for ($i = 0; $i -lt $startLineIdx; $i++) {
    $charStart += $arr[$i].Length + 1
  }

  $braceOpen = $content.IndexOf("{", $charStart)
  if ($braceOpen -lt 0) {
    return @{ text = $content; removed = $false; name = $fnName }
  }

  $depth = 0
  $braceClose = -1
  for ($j = $braceOpen; $j -lt $content.Length; $j++) {
    $ch = $content[$j]
    if ($ch -eq "{") { $depth++ }
    elseif ($ch -eq "}") {
      $depth--
      if ($depth -eq 0) {
        $braceClose = $j
        break
      }
    }
  }

  if ($braceClose -lt 0) {
    return @{ text = $content; removed = $false; name = $fnName }
  }

  $endRemove = $braceClose + 1
  if ($endRemove -lt $content.Length -and $content[$endRemove] -eq "`n") {
    $endRemove++
  }

  $updated = $content.Remove($charStart, $endRemove - $charStart)
  return @{ text = $updated; removed = $true; name = $fnName }
}

# Supprimer en partant de la ligne la plus basse (2042) afin de ne pas decaler la ligne 1943
$res2 = Remove-FunctionAtLine $raw 2042
if ($res2.removed) {
  Write-Host ("OK - Deuxieme declaration de '{0}' (vers ligne 2042) supprimee." -f $res2.name) -ForegroundColor Green
  $raw = $res2.text
} else {
  $res1 = Remove-FunctionAtLine $raw 1943
  if ($res1.removed) {
    Write-Host ("OK - Deuxieme declaration de '{0}' (vers ligne 1943) supprimee." -f $res1.name) -ForegroundColor Green
    $raw = $res1.text
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green