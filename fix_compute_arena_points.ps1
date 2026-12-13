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

$scoringPath = Join-Path $projectRoot "src\lib\scoring.ts"
if (-not (Test-Path $scoringPath)) {
  throw "Fichier introuvable : $scoringPath"
}

$rawScoring = ([System.IO.File]::ReadAllText($scoringPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
if (-not $rawScoring.Contains("export function computeArenaPoints")) {
  $addition = @(
    "",
    "export interface ArenaShareEntry {",
    "  model_id?: string;",
    "  model?: string;",
    "  persuasion_share?: number;",
    "  share?: number;",
    "  points?: number;",
    "  points_awarded?: number;",
    "  rationale?: string;",
    "}",
    "",
    "export function computeArenaPoints(",
    "  entries: ArenaShareEntry[] | Record<string, number>,",
    "  poolPoints = 100",
    "): Record<string, number> {",
    "  const pool = Number.isFinite(poolPoints) && poolPoints > 0 ? poolPoints : 100;",
    "  const items: Array<{ key: string; weight: number }> = [];",
    "",
    "  if (Array.isArray(entries)) {",
    "    for (let i = 0; i < entries.length; i++) {",
    "      const e = entries[i] ?? {};",
    "      const rawKey = (e.model_id || e.model || `participant_${i + 1}`).trim();",
    "      const rawWeight =",
    "        typeof e.persuasion_share === 'number' && Number.isFinite(e.persuasion_share) ? e.persuasion_share :",
    "        typeof e.share === 'number' && Number.isFinite(e.share) ? e.share :",
    "        typeof e.points_awarded === 'number' && Number.isFinite(e.points_awarded) ? e.points_awarded :",
    "        typeof e.points === 'number' && Number.isFinite(e.points) ? e.points :",
    "        0;",
    "      items.push({ key: rawKey, weight: Math.max(0, rawWeight) });",
    "    }",
    "  } else if (entries && typeof entries === 'object') {",
    "    for (const [k, v] of Object.entries(entries)) {",
    "      const cleanKey = k.trim();",
    "      if (!cleanKey) continue;",
    "      const num = typeof v === 'number' && Number.isFinite(v) ? v : 0;",
    "      items.push({ key: cleanKey, weight: Math.max(0, num) });",
    "    }",
    "  }",
    "",
    "  if (items.length === 0) return {};",
    "  const totalWeight = items.reduce((acc, it) => acc + it.weight, 0);",
    "  const result: Record<string, number> = {};",
    "  let assigned = 0;",
    "",
    "  for (let i = 0; i < items.length; i++) {",
    "    const it = items[i];",
    "    let pts = 0;",
    "    if (i === items.length - 1) {",
    "      pts = Number(Math.max(0, pool - assigned).toFixed(2));",
    "    } else if (totalWeight > 0) {",
    "      pts = Number(((it.weight / totalWeight) * pool).toFixed(2));",
    "      assigned = Number((assigned + pts).toFixed(2));",
    "    } else {",
    "      pts = Number((pool / items.length).toFixed(2));",
    "      assigned = Number((assigned + pts).toFixed(2));",
    "    }",
    "    result[it.key] = (result[it.key] ?? 0) + pts;",
    "  }",
    "",
    "  return result;",
    "}"
  ) -join "`n"

  [System.IO.File]::WriteAllText($scoringPath, $rawScoring.TrimEnd() + $addition + "`n", $utf8NoBom)
  Write-Host "OK - computeArenaPoints ajoute dans src/lib/scoring.ts." -ForegroundColor Green
}

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green