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
if (Test-Path $homePath) {
  $raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

  # 1. Supprimer toute occurrence existante de la checkbox distinctModelsOnlyCheckbox
  $raw = [regex]::Replace(
    $raw,
    '\s*<label\s+htmlFor="distinctModelsOnlyCheckbox"[\s\S]*?</label>\s*',
    "`n"
  )

  $checkboxJsx = @(
    '            <label htmlFor="distinctModelsOnlyCheckbox" className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-slate-700/80 bg-slate-900/70 px-3 py-1.5 text-xs font-medium text-slate-200">',
    '              <input',
    '                id="distinctModelsOnlyCheckbox"',
    '                type="checkbox"',
    '                checked={distinctModelsOnly}',
    '                onChange={(e) => setDistinctModelsOnly(e.target.checked)}',
    '                className="h-4 w-4 rounded border-slate-600 bg-slate-950 text-indigo-500 focus:ring-indigo-500"',
    '              />',
    '              <span>{trDb("home.distinct_models_only")}</span>',
    '            </label>'
  ) -join "`n"

  # 2. Placer la checkbox dans l'arene authentifiee (juste avant le bouton de lancement du debat/duel ou avant ArenaHeader)
  $placed = $false
  $launchMatch = [regex]::Match($raw, '<button[^>]*(?:launch|start|debatt|debate|duel)[^>]*>|<button[^>]*onClick=\{[^}]*(?:handleStart|startDebate|runDebate|launchDebate)[^}]*\}', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
  if ($launchMatch.Success) {
    $raw = $raw.Insert($launchMatch.Index, $checkboxJsx + "`n")
    $placed = $true
  }

  if (-not $placed) {
    $headerMatch = [regex]::Match($raw, '<ArenaHeader\b')
    if ($headerMatch.Success) {
      $afterHeader = $raw.IndexOf("/>", $headerMatch.Index)
      if ($afterHeader -gt 0) {
        $insertPos = $afterHeader + 2
        $raw = $raw.Insert($insertPos, "`n" + $checkboxJsx)
        $placed = $true
      }
    }
  }

  # 3. Peupler tout <select> vide dont l'id/name/value/label voisin mentionne timeout ou duree
  $timeoutOptions = @(
    '              <option value={15}>{trDb("home.timeout_15s")}</option>',
    '              <option value={30}>{trDb("home.timeout_30s")}</option>',
    '              <option value={45}>{trDb("home.timeout_45s")}</option>',
    '              <option value={60}>{trDb("home.timeout_60s")}</option>',
    '              <option value={90}>{trDb("home.timeout_90s")}</option>',
    '              <option value={120}>{trDb("home.timeout_120s")}</option>'
  ) -join "`n"

  $raw = [regex]::Replace(
    $raw,
    '(<select\b[^>]*>)(\s*)(</select>)',
    {
      param($m)
      $openTag = $m.Groups[1].Value
      $closeTag = $m.Groups[3].Value
      $startIdx = [Math]::Max(0, $m.Index - 220)
      $contextBefore = $raw.Substring($startIdx, $m.Index - $startIdx)
      if (($openTag + " " + $contextBefore) -match '(?:timeout|Timeout|orch|participant|sec|Sec|duree|Duree)') {
        return ($openTag + "`n" + $timeoutOptions + "`n            " + $closeTag)
      }
      return $m.Value
    }
  )

  [System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
  Write-Host "OK - Checkbox LLMs distincts repositionnee sur l'arene et combos timeouts mis a jour." -ForegroundColor Green
}

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green