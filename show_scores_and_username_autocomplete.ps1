$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Ajouter autoComplete="username" sur l'input type="email" de login
$raw = [regex]::Replace(
  $raw,
  '(<input(?![^>]*\bautoComplete\b)[\s\S]*?\btype="email"[\s\S]*?/>)',
  {
    param($m)
    $tag = $m.Value
    if ($tag -match '\s*/>$') {
      [regex]::Replace($tag, '\s*/>$', ' autoComplete="username" />')
    } else {
      $tag
    }
  }
)

# 2. Afficher lastPersuasionScores juste au-dessus du bloc {summary && (
$scoresBlock = @'
            {lastPersuasionScores.length > 0 && (
              <div className="rounded-xl border border-amber-800/50 bg-slate-900/90 backdrop-blur-sm p-5 space-y-3">
                <h3 className="text-xs uppercase tracking-wider text-amber-300 font-semibold">
                  {tDb("arena.persuasion_title", "Evaluation de force de persuasion")}
                </h3>
                <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                  {lastPersuasionScores.map((sc, idx) => (
                    <div
                      key={`${sc.model_id}-${idx}`}
                      className="rounded-lg border border-slate-800 bg-slate-950/90 p-3 space-y-1 text-xs"
                    >
                      <div className="flex items-center justify-between gap-2">
                        <span className="font-mono text-emerald-300 break-all">
                          {sc.model_id}
                        </span>
                        <span className="font-semibold text-amber-300 shrink-0">
                          {sc.points_awarded} pts ({sc.persuasion_share.toFixed(1)}%)
                        </span>
                      </div>
                      {sc.rationale && (
                        <p className="text-slate-300">{sc.rationale}</p>
                      )}
                    </div>
                  ))}
                </div>
              </div>
            )}

            {summary && (
'@ -replace "`r`n", "`n"

$summaryAnchor = "            {summary && ("
if ($raw.Contains($summaryAnchor) -and -not $raw.Contains("lastPersuasionScores.length > 0")) {
  $raw = $raw.Replace($summaryAnchor, $scoresBlock)
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - autoComplete username et affichage des scores mis a jour dans src/app/page.tsx." -ForegroundColor Green

# 3. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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
foreach ($key in $pages.Keys) {
  $p = $pages[$key]
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $tsLines += ('  "{0}": "{1}",' -f $key, (Format-BerlinDateTime $lw))
  } else {
    $tsLines += ('  "{0}": "",' -f $key)
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green