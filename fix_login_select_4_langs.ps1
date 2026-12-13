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

# 1. Deduplication stricte dans src/lib/i18n-db.ts
$i18nPath = Join-Path $projectRoot "src\lib\i18n-db.ts"
if (Test-Path $i18nPath) {
  $rawI18n = ([System.IO.File]::ReadAllText($i18nPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $targetReturn = '  return { lang: activeLang, availableLangs, translations: map, tr, loaded };'
  $dedupSnippet = @(
    '  const uniqueAvailableLangs = Array.from(',
    '    new Map(availableLangs.map((item) => [normalizeLangCode(item.code), item])).values()',
    '  ).filter((item) => item.code.length > 0);',
    '  return { lang: activeLang, availableLangs: uniqueAvailableLangs, translations: map, tr, loaded };'
  ) -join "`n"

  if ($rawI18n.Contains($targetReturn) -and -not $rawI18n.Contains("uniqueAvailableLangs")) {
    $rawI18n = $rawI18n.Replace($targetReturn, $dedupSnippet)
    [System.IO.File]::WriteAllText($i18nPath, $rawI18n, $utf8NoBom)
    Write-Host "OK - uniqueAvailableLangs applique dans i18n-db.ts." -ForegroundColor Green
  }
}

# 2. Verifier et nettoyer d'eventuelles options dupliquees dans src/app/page.tsx
$homePath = $pages["home"]
if (Test-Path $homePath) {
  $rawHome = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $updatedHome = [regex]::Replace(
    $rawHome,
    '\{dbLangs\.map\(\(l\)\s*=>\s*\(<option\s+key=\{l\.code\}\s+value=\{l\.code\}>\{l\.label\}</option>\)\)\}',
    '{Array.from(new Map(dbLangs.map((l) => [l.code.toLowerCase(), l])).values()).map((l) => (<option key={l.code} value={l.code}>{l.label}</option>))}'
  )
  if ($updatedHome -ne $rawHome) {
    [System.IO.File]::WriteAllText($homePath, $updatedHome, $utf8NoBom)
    Write-Host "OK - Select langue deduplicite dans src/app/page.tsx." -ForegroundColor Green
  }
}

# 3. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green