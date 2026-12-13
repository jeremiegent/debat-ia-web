$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$targetFiles = @(
  (Join-Path $projectRoot "src\app\profil\page.tsx"),
  (Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx")
)

$oldProp = 'onLangChange={(next) => handleLangChange(next as UiLang)}'
$newProp = 'onLangChange={(next) => { const v = next as UiLang; setUiLang(v); if (typeof window !== "undefined") window.localStorage.setItem("debat_ui_lang", v); }}'

foreach ($fp in $targetFiles) {
  if (-not (Test-Path $fp)) { continue }
  $raw = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $updated = $raw.Replace($oldProp, $newProp)
  [System.IO.File]::WriteAllText($fp, $updated, $utf8NoBom)
  Write-Host "OK - onLangChange corrige dans $fp." -ForegroundColor Green
}

# Rafraichir src/lib/page-timestamps.ts en heure allemande (Europe/Berlin)
$pages = @{
  "home"          = Join-Path $projectRoot "src\app\page.tsx"
  "hall-of-fame"  = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
  "profil"        = Join-Path $projectRoot "src\app\profil\page.tsx"
  "documentation" = Join-Path $projectRoot "src\app\documentation\page.tsx"
  "guide-cles"    = Join-Path $projectRoot "src\app\guide-cles\page.tsx"
  "reset-pw"      = Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"
}

$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")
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
foreach ($kv in $pages.GetEnumerator()) {
  $p = $kv.Value
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $utcDt = $lw.ToUniversalTime()
    $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
    $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
    $formatted = ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
    $tsLines += ('  "{0}": "{1}",' -f $kv.Key, $formatted)
  } else {
    $tsLines += ('  "{0}": "",' -f $kv.Key)
  }
}
$tsLines += "};"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green