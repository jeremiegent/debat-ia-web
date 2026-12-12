$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$profilPath = Join-Path $projectRoot "src\app\profil\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $profilPath)) {
  Write-Error "Fichier introuvable : $profilPath"
}

$raw = [System.IO.File]::ReadAllText($profilPath, [System.Text.Encoding]::UTF8)
$fixed = $raw.Replace('saving ? (lang === "en"', 'saving ? (uiLang === "en"')
[System.IO.File]::WriteAllText($profilPath, $fixed, $utf8NoBom)
Write-Host "OK - uiLang corrigé dans src/app/profil/page.tsx." -ForegroundColor Green

# Rafraîchir les horodatages en heure allemande (Europe/Berlin)
$pages = @{
  "home"          = Join-Path $projectRoot "src\app\page.tsx"
  "hall-of-fame"  = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
  "profil"        = Join-Path $projectRoot "src\app\profil\page.tsx"
  "documentation" = Join-Path $projectRoot "src\app\documentation\page.tsx"
  "guide-cles"    = Join-Path $projectRoot "src\app\guide-cles\page.tsx"
  "reset-pw"      = Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"
}

$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")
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
    $utcDt = $lw.ToUniversalTime()
    $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
    $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
    $formatted = ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
    $lines += ('  "{0}": "{1}",' -f $key, $formatted)
  } else {
    $lines += ('  "{0}": "",' -f $key)
  }
}
$lines += "};"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
[System.IO.File]::WriteAllText($tsLibPath, ($lines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis à jour." -ForegroundColor Green