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

foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $langVar = if ($pKey -eq "hall-of-fame") { "lang" } else { "uiLang" }
  $hookCall = ('  const { tr: trDb } = useDbTranslations(__LANG__);' -replace '__LANG__', $langVar)

  # 1. Supprimer toute occurrence existante de useDbTranslations(...)
  $stripped = New-Object System.Collections.Generic.List[string]
  foreach ($ln in $lines) {
    if ($ln.Trim().StartsWith("const { tr: trDb } = useDbTranslations(")) {
      continue
    }
    $stripped.Add($ln)
  }

  # 2. Inserer apres la declaration de uiLang/lang si trouvee, sinon juste avant le premier "return ("
  $targetStatePattern = if ($langVar -eq "lang") {
    'const\s*\[\s*lang\b'
  } else {
    'const\s*\[\s*uiLang\b'
  }

  $out = New-Object System.Collections.Generic.List[string]
  $inserted = $false
  $stateFound = $false

  foreach ($ln in $stripped) {
    $out.Add($ln)
    if (-not $inserted -and ($ln -match $targetStatePattern)) {
      $stateFound = $true
      # Si la declaration est sur une seule ligne (contient "] ="), on insere juste apres
      if ($ln -match '\]\s*=') {
        $out.Add($hookCall)
        $inserted = $true
      }
      continue
    }
    if (-not $inserted -and $stateFound -and ($ln -match '\]\s*=')) {
      $out.Add($hookCall)
      $inserted = $true
    }
  }

  if (-not $inserted) {
    $finalWithReturn = New-Object System.Collections.Generic.List[string]
    $doneReturn = $false
    foreach ($ln in $out) {
      if (-not $doneReturn -and ($ln.TrimStart() -match '^return\s*\(')) {
        $finalWithReturn.Add($hookCall)
        $doneReturn = $true
      }
      $finalWithReturn.Add($ln)
    }
    $out = $finalWithReturn
  }

  [System.IO.File]::WriteAllText($pPath, (($out.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Hook repositionne sur $pKey." -ForegroundColor Green
}

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green