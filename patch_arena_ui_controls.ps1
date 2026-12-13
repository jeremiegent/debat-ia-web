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

  # 1. Supprimer d'eventuelles anciennes injections mal placees de distinctModelsOnlyCheckbox
  $raw = [regex]::Replace(
    $raw,
    '\s*<label\s+htmlFor="distinctModelsOnlyCheckbox"[\s\S]*?</label>\s*',
    "`n"
  )

  # 2. Remplir tout <select> qui n'a pas encore d'enfants <option> lorsqu'il est precede d'un label/texte timeout ou qu'il est le select timeout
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

  $raw = [regex]::Replace(
    $raw,
    '(<select\b[^>]*>)(\s*)(</select>)',
    {
      param($m)
      $openTag = $m.Groups[1].Value
      $closeTag = $m.Groups[3].Value
      $winStart = [Math]::Max(0, $m.Index - 350)
      $preceding = $raw.Substring($winStart, $m.Index - $winStart)
      if (($openTag + " " + $preceding) -match '(?:timeout|Timeout|orchestratorTimeout|participantTimeout|sec|Sec)') {
        return ($openTag + $timeoutOptionsBlock + $closeTag)
      }
      return $m.Value
    }
  )

  # 3. Ajouter l'option multi_duel dans le select de mode si un <option value="duel"> existe
  if (-not $raw.Contains('value="multi_duel"') -and $raw.Contains('value="duel"')) {
    $raw = [regex]::Replace(
      $raw,
      '(<option\s+value="duel"[^>]*>.*?</option>)',
      '$1' + "`n" + '              <option value="multi_duel">{trDb("home.mode_multi_duel")}</option>'
    )
  }

  # 4. Inserer la checkbox LLMs distincts (cochee par defaut) juste au-dessus du bouton Lancer le debat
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

  $launchBtnMatch = [regex]::Match($raw, '<button\b[^>]*>\s*\{trDb\("home\.launch[^"]*"\)\}\s*</button>|<button\b[^>]*>\s*Lancer le d[eé]bat\s*</button>')
  if ($launchBtnMatch.Success) {
    $raw = $raw.Insert($launchBtnMatch.Index, $checkboxJsx + "`n")
  }

  [System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
  Write-Host "OK - Combos timeouts, option multi_duel et checkbox LLMs distincts ajoutes dans src/app/page.tsx." -ForegroundColor Green
}

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green