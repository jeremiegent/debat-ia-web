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
$srcLines = $raw -split "`n"

Write-Host "--- Apercu des <select> dans src/app/page.tsx ---" -ForegroundColor Cyan
for ($i = 0; $i -lt $srcLines.Count; $i++) {
  if ($srcLines[$i] -match "<select\b") {
    $start = [Math]::Max(0, $i - 2)
    $end = [Math]::Min($srcLines.Count - 1, $i + 4)
    Write-Host ("Ligne {0}:" -f ($i + 1)) -ForegroundColor Yellow
    for ($j = $start; $j -le $end; $j++) {
      Write-Host ("  {0}: {1}" -f ($j + 1), $srcLines[$j])
    }
  }
}

# 1. Nettoyer toute ancienne checkbox distinctModelsOnlyCheckbox
$raw = [regex]::Replace(
  $raw,
  '\s*<label\s+htmlFor="distinctModelsOnlyCheckbox"[\s\S]*?</label>\s*',
  "`n"
)
$raw = [regex]::Replace(
  $raw,
  '\s*<div\s+className="mb-3 flex items-center justify-between gap-3">\s*<label\s+htmlFor="distinctModelsOnlyCheckbox"[\s\S]*?</label>\s*</div>\s*',
  "`n"
)

# 2. Remplir tout <select ...>...</select> vide lie aux timeouts
$timeoutOptionsBlock = @(
  '',
  '              <option value={15}>{trDb("home.timeout_15s")}</option>',
  '              <option value={30}>{trDb("home.timeout_30s")}</option>',
  '              <option value={45}>{trDb("home.timeout_45s")}</option>',
  '              <option value={60}>{trDb("home.timeout_60s")}</option>',
  '              <option value={90}>{trDb("home.timeout_90s")}</option>',
  '              <option value={120}>{trDb("home.timeout_120s")}</option>',
  '            '
) -join "`n"

$timeoutInjectedCount = 0
$raw = [regex]::Replace(
  $raw,
  '(<select\b[^>]*>)(\s*)(</select>)',
  {
    param($m)
    $openTag = $m.Groups[1].Value
    $closeTag = $m.Groups[3].Value
    $winStart = [Math]::Max(0, $m.Index - 450)
    $preceding = $raw.Substring($winStart, $m.Index - $winStart)
    if (($openTag + " " + $preceding) -match '(?i)(timeout|orchestrator|participant|relance|sec)') {
      $script:timeoutInjectedCount++
      return ($openTag + $timeoutOptionsBlock + $closeTag)
    }
    return $m.Value
  }
)
Write-Host "Selects timeout remplis : $timeoutInjectedCount" -ForegroundColor Green

# 3. Ajouter l'option multi_duel si value="duel" est present
if (-not $raw.Contains('value="multi_duel"') -and $raw.Contains('value="duel"')) {
  $raw = [regex]::Replace(
    $raw,
    '(<option\s+value="duel"[^>]*>.*?</option>)',
    '$1' + "`n" + '              <option value="multi_duel">{trDb("home.mode_multi_duel")}</option>'
  )
  Write-Host "Option multi_duel ajoutee." -ForegroundColor Green
}

# 4. Inserer la checkbox LLMs distincts juste avant le premier <button apres <ArenaHeader
$checkboxJsx = @(
  '            <div className="mb-3 flex items-center justify-between gap-3">',
  '              <label htmlFor="distinctModelsOnlyCheckbox" className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-slate-700/80 bg-slate-900/70 px-3 py-1.5 text-xs font-medium text-slate-200">',
  '                <input',
  '                  id="distinctModelsOnlyCheckbox"',
  '                  type="checkbox"',
  '                  checked={distinctModelsOnly}',
  '                  onChange={(e) => setDistinctModelsOnly(e.target.checked)}',
  '                  className="h-4 w-4 rounded border-slate-600 bg-slate-950 text-indigo-500 focus:ring-indigo-500"',
  '                />',
  '                <span>{trDb("home.distinct_models_only")}</span>',
  '              </label>',
  '            </div>'
) -join "`n"

$headerIdx = $raw.IndexOf("<ArenaHeader")
if ($headerIdx -ge 0) {
  $btnAfterHeader = [regex]::Match($raw.Substring($headerIdx), '<button\b')
  if ($btnAfterHeader.Success) {
    $insertAt = $headerIdx + $btnAfterHeader.Index
    $raw = $raw.Insert($insertAt, $checkboxJsx + "`n")
    Write-Host "Checkbox LLMs distincts placee sur l'arene authentifiee." -ForegroundColor Green
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green