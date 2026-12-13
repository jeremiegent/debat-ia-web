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

function Replace-SelectInner([string]$content, [string]$selectId, [string]$innerOptionsBlock) {
  $pattern = '(<select\b[^>]*\bid="' + [regex]::Escape($selectId) + '"[^>]*>)([\s\S]*?)(</select>)'
  if ([regex]::IsMatch($content, $pattern)) {
    return [regex]::Replace($content, $pattern, {
      param($m)
      return ($m.Groups[1].Value + "`n" + $innerOptionsBlock + "`n                    " + $m.Groups[3].Value)
    }, 1)
  }
  return $content
}

$homePath = $pages["home"]
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Options des timeouts (en ms pour correspondre a orchestratorTimeoutMs / participantTimeoutMs)
$timeoutInner = @(
  '                      <option value={15000}>{trDb("home.timeout_15s")}</option>',
  '                      <option value={30000}>{trDb("home.timeout_30s")}</option>',
  '                      <option value={45000}>{trDb("home.timeout_45s")}</option>',
  '                      <option value={60000}>{trDb("home.timeout_60s")}</option>',
  '                      <option value={90000}>{trDb("home.timeout_90s")}</option>',
  '                      <option value={120000}>{trDb("home.timeout_120s")}</option>'
) -join "`n"

$raw = Replace-SelectInner -content $raw -selectId "orchTimeout" -innerOptionsBlock $timeoutInner
$raw = Replace-SelectInner -content $raw -selectId "partTimeout" -innerOptionsBlock $timeoutInner

# 2. Ajouter l'option multi_duel dans #modeSelect si absente
$modePattern = '(<select\b[^>]*\bid="modeSelect"[^>]*>)([\s\S]*?)(</select>)'
$modeMatch = [regex]::Match($raw, $modePattern)
if ($modeMatch.Success) {
  $modeInner = $modeMatch.Groups[2].Value
  if (-not $modeInner.Contains('value="multi_duel"')) {
    $newModeInner = $modeInner.TrimEnd() + "`n" + '                      <option value="multi_duel">{trDb("home.mode_multi_duel")}</option>' + "`n                    "
    $raw = $raw.Remove($modeMatch.Index, $modeMatch.Length).Insert(
      $modeMatch.Index,
      $modeMatch.Groups[1].Value + $newModeInner + $modeMatch.Groups[3].Value
    )
  }
}

# 3. Retirer toute ancienne checkbox distinctModelsOnlyCheckbox et la placer juste apres #modelMode
$raw = [regex]::Replace(
  $raw,
  '\s*<div\s+className="mb-3 flex items-center justify-between gap-3">\s*<label\s+htmlFor="distinctModelsOnlyCheckbox"[\s\S]*?</label>\s*</div>\s*',
  "`n"
)
$raw = [regex]::Replace(
  $raw,
  '\s*<label\s+htmlFor="distinctModelsOnlyCheckbox"[\s\S]*?</label>\s*',
  "`n"
)

$checkboxAfterModelMode = @(
  '',
  '                <div className="mt-2 flex items-center justify-between gap-3">',
  '                  <label htmlFor="distinctModelsOnlyCheckbox" className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-slate-700/80 bg-slate-900/70 px-3 py-1.5 text-xs font-medium text-slate-200">',
  '                    <input',
  '                      id="distinctModelsOnlyCheckbox"',
  '                      type="checkbox"',
  '                      checked={distinctModelsOnly}',
  '                      onChange={(e) => setDistinctModelsOnly(e.target.checked)}',
  '                      className="h-4 w-4 rounded border-slate-600 bg-slate-950 text-indigo-500 focus:ring-indigo-500"',
  '                    />',
  '                    <span>{trDb("home.distinct_models_only")}</span>',
  '                  </label>',
  '                </div>'
) -join "`n"

$modelModeClosePattern = '(<select\b[^>]*\bid="modelMode"[^>]*>[\s\S]*?</select>)'
$modelModeMatch = [regex]::Match($raw, $modelModeClosePattern)
if ($modelModeMatch.Success) {
  $insertPos = $modelModeMatch.Index + $modelModeMatch.Length
  $raw = $raw.Insert($insertPos, $checkboxAfterModelMode)
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - #orchTimeout, #partTimeout, #modeSelect (multi_duel) et checkbox LLMs distincts mis a jour." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green