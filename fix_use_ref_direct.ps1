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
Write-Host "--- Premieres lignes de src/app/page.tsx ---" -ForegroundColor Cyan
for ($i = 0; $i -lt [Math]::Min(15, $linesArr.Count); $i++) {
  Write-Host ("  {0}: {1}" -f ($i + 1), $linesArr[$i])
}

$hasReactUseRefImport = $raw -match 'import\s+(?:\*\s+as\s+React|\{[^}]*\buseRef\b[^}]*\})[\s\S]*?from\s+[''"]react[''"]'
if (-not $hasReactUseRefImport) {
  $useClientPattern = '^("use client";?\s*\n|''use client'';?\s*\n)'
  if ($raw -match $useClientPattern) {
    $raw = [regex]::Replace($raw, $useClientPattern, '$1import { useRef } from "react";' + "`n", 1)
  } else {
    $raw = 'import { useRef } from "react";' + "`n" + $raw
  }
  Write-Host "OK - import { useRef } from ""react""; ajoute en haut de src/app/page.tsx." -ForegroundColor Green
} else {
  Write-Host "OK - useRef deja importe dans src/app/page.tsx." -ForegroundColor Green
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green