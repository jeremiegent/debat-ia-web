$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Supprimer la reference orpheline a EXTRA_LABELS
$raw = [regex]::Replace($raw, '(?m)^[ \t]*const lx = EXTRA_LABELS\[uiLang\];\r?\n', '')

# 2. Remplacer handleSurpriseMe pour utiliser les traductions BDD (tDb) sans SURPRISE_TOPICS_BY_LANG
$newSurpriseFn = @'
  function handleSurpriseMe() {
    setErrorMsg(null);
    const dbTopicKeys = [
      "arena.surprise_topic_1",
      "arena.surprise_topic_2",
      "arena.surprise_topic_3",
      "arena.surprise_topic_4",
      "arena.surprise_topic_5",
    ];
    const poolTopics = dbTopicKeys
      .map((k) => tDb(k, ""))
      .filter((txt) => txt.trim().length > 0);
    const pickedTopic =
      poolTopics.length > 0
        ? poolTopics[Math.floor(Math.random() * poolTopics.length)]
        : tDb("arena.topic_placeholder", t.topicPlaceholder);
    const pickedMode: "debate" | "dialogue" =
      Math.random() < 0.45 ? "dialogue" : "debate";
    const pickedParticipants = 2 + Math.floor(Math.random() * 4);
    const pickedTurns = 2 + Math.floor(Math.random() * 3);

    setClassifiedDomainId(null);
    setClassifiedSubdomainId(null);
    setTopic(pickedTopic);
    setMode(pickedMode);
    setParticipantCount(pickedParticipants);
    setDialogueTurns(pickedTurns);
    setOrchestratorSelectionMode("auto");
    setModelSelectionMode("auto");
  }
'@ -replace "`r`n", "`n"

$raw = [regex]::Replace(
  $raw,
  '(?ms)  function handleSurpriseMe\(\) \{[\s\S]*?\n  \}',
  $newSurpriseFn
)

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - EXTRA_LABELS et SURPRISE_TOPICS_BY_LANG remplaces par tDb dans src/app/page.tsx." -ForegroundColor Green

# 3. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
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