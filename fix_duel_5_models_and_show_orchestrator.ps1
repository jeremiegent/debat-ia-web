$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Ajouter l'etat orchestratorModelUsed juste apres orchestratorModel
$orchStateAnchor = '  const [orchestratorModel, setOrchestratorModel] = useState<string>("");'
if ($raw.Contains($orchStateAnchor) -and -not $raw.Contains("orchestratorModelUsed")) {
  $raw = $raw.Replace(
    $orchStateAnchor,
    $orchStateAnchor + "`n" + '  const [orchestratorModelUsed, setOrchestratorModelUsed] = useState<string | null>(null);'
  )
}

# 2. Enregistrer orchestratorModelUsed lors du framing et du summary
$framingSetAnchor = "      setFraming(framingText);"
if ($raw.Contains($framingSetAnchor) -and -not $raw.Contains("setOrchestratorModelUsed(framingRes.orchestratorModelUsed")) {
  $raw = $raw.Replace(
    $framingSetAnchor,
    $framingSetAnchor + "`n" + "      if (typeof framingRes.orchestratorModelUsed === `"string`" && framingRes.orchestratorModelUsed.trim()) { setOrchestratorModelUsed(framingRes.orchestratorModelUsed.trim()); }"
  )
}

$raw = $raw.Replace(
  "        setSummary(sumRes.summary);",
  "        setSummary(sumRes.summary);`n        if (typeof sumRes.orchestratorModelUsed === `"string`" && sumRes.orchestratorModelUsed.trim()) { setOrchestratorModelUsed(sumRes.orchestratorModelUsed.trim()); }"
)

# 3. Corriger la collecte des modelIds dans SCORING_MODULE pour prioriser dialogueEntries en mode dialogue
$oldModelIdsBlock = @'
    if (Array.isArray(participants)) {
      for (const p of participants) {
        const m = typeof p.modelUsed === "string" ? p.modelUsed.trim() : "";
        if (m && m !== "auto..." && m !== "en attente..." && !modelIds.includes(m)) {
          modelIds.push(m);
        }
      }
    }
    if (modelIds.length === 0 && Array.isArray(selectedModels)) {
      for (const m of selectedModels) {
        if (typeof m === "string" && m.trim() && !modelIds.includes(m.trim())) {
          modelIds.push(m.trim());
        }
      }
    }
'@ -replace "`r`n", "`n"

$newModelIdsBlock = @'
    if (Array.isArray(dialogueEntries) && dialogueEntries.length > 0) {
      for (const d of dialogueEntries) {
        const m = typeof d.modelUsed === "string" ? d.modelUsed.trim() : "";
        if (m && m !== "auto..." && m !== "en attente..." && !modelIds.includes(m)) {
          modelIds.push(m);
        }
      }
    }
    if (modelIds.length === 0 && Array.isArray(participants) && participants.length > 0) {
      for (const p of participants) {
        const m = typeof p.modelUsed === "string" ? p.modelUsed.trim() : "";
        if (m && m !== "auto..." && m !== "en attente..." && !modelIds.includes(m)) {
          modelIds.push(m);
        }
      }
    }
    if (modelIds.length === 0 && mode !== "dialogue" && Array.isArray(selectedModels)) {
      const limitCount = Math.max(1, Number(participantCount) || 2);
      for (const m of selectedModels.slice(0, limitCount)) {
        if (typeof m === "string" && m.trim() && !modelIds.includes(m.trim())) {
          modelIds.push(m.trim());
        }
      }
    }
'@ -replace "`r`n", "`n"

if ($raw.Contains($oldModelIdsBlock)) {
  $raw = $raw.Replace($oldModelIdsBlock, $newModelIdsBlock)
}

# 4. Afficher le nom du LLM orchestrateur sur le cadrage et la synthese
$framingHeaderAnchor = @'
                  <h3 className="text-xs uppercase tracking-wider text-indigo-400 font-semibold">
                    {t.framingTitle}
                  </h3>
'@ -replace "`r`n", "`n"

$framingHeaderWithModel = @'
                  <div className="flex flex-wrap items-center gap-2">
                    <h3 className="text-xs uppercase tracking-wider text-indigo-400 font-semibold">
                      {t.framingTitle}
                    </h3>
                    {orchestratorModelUsed && (
                      <span className="rounded bg-indigo-950/80 border border-indigo-700/50 px-2 py-0.5 font-mono text-[11px] text-indigo-200">
                        {orchestratorModelUsed}
                      </span>
                    )}
                  </div>
'@ -replace "`r`n", "`n"

if ($raw.Contains($framingHeaderAnchor)) {
  $raw = $raw.Replace($framingHeaderAnchor, $framingHeaderWithModel)
}

$summaryHeaderAnchor = @'
                  <h3 className="text-xs uppercase tracking-wider text-emerald-400 font-semibold">
                    {t.summaryTitle}
                  </h3>
'@ -replace "`r`n", "`n"

$summaryHeaderWithModel = @'
                  <div className="flex flex-wrap items-center gap-2">
                    <h3 className="text-xs uppercase tracking-wider text-emerald-400 font-semibold">
                      {t.summaryTitle}
                    </h3>
                    {orchestratorModelUsed && (
                      <span className="rounded bg-emerald-950/80 border border-emerald-700/50 px-2 py-0.5 font-mono text-[11px] text-emerald-200">
                        {orchestratorModelUsed}
                      </span>
                    )}
                  </div>
'@ -replace "`r`n", "`n"

if ($raw.Contains($summaryHeaderAnchor)) {
  $raw = $raw.Replace($summaryHeaderAnchor, $summaryHeaderWithModel)
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (modeles actifs du duel + nom de l'orchestrateur)." -ForegroundColor Green

# 5. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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
    $line = '  "' + $key + '": "' + (Format-BerlinDateTime $lw) + '",'
    $tsLines += $line
  } else {
    $line = '  "' + $key + '": "",'
    $tsLines += $line
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green