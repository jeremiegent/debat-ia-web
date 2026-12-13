$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}
if (-not (Test-Path $routePath)) {
  throw "Fichier introuvable : $routePath"
}

# 1. Mettre a jour src/app/page.tsx
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1a. Ajouter l'etat distinctLlmsOnly juste apres modelSelectionMode
$modelModeStateAnchor = '  const [modelSelectionMode, setModelSelectionMode] = useState<"auto" | "manual">("auto");'
if ($homeRaw.Contains($modelModeStateAnchor) -and -not $homeRaw.Contains("distinctLlmsOnly")) {
  $homeRaw = $homeRaw.Replace(
    $modelModeStateAnchor,
    $modelModeStateAnchor + "`n" + '  const [distinctLlmsOnly, setDistinctLlmsOnly] = useState<boolean>(true);'
  )
}

# 1b. Alimenter rawEvalText avec les scores reels de persuasion et passer distinctOnly: distinctLlmsOnly
$targetLine = '      const rawEvalText = "";'
$replacementBlock = @'
      const evalLines: string[] = [];
      if (Array.isArray(participants)) {
        for (const p of participants) {
          const m = typeof p.modelUsed === "string" ? p.modelUsed.trim() : "";
          const sc = typeof p.persuasionScore === "number" ? p.persuasionScore : null;
          if (m && sc !== null && Number.isFinite(sc) && sc > 0) {
            evalLines.push(`${m}: ${sc} pts${p.judgeRationale ? ` - ${p.judgeRationale}` : ""}`);
          }
        }
      }
      if (evalLines.length === 0 && Array.isArray(dialogueEvaluations)) {
        for (const ev of dialogueEvaluations) {
          const m = typeof ev.model === "string" ? ev.model.trim() : "";
          const sc = typeof ev.score === "number" ? ev.score : null;
          if (m && sc !== null && Number.isFinite(sc) && sc > 0) {
            evalLines.push(`${m}: ${sc} pts${ev.rationale ? ` - ${ev.rationale}` : ""}`);
          }
        }
      }
      const rawEvalText = evalLines.join("\n");
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($targetLine)) {
  $homeRaw = $homeRaw.Replace($targetLine, $replacementBlock)
}

$homeRaw = $homeRaw.Replace(
  "distinctOnly: true,",
  "distinctOnly: distinctLlmsOnly,"
)

# 1c. Ajouter la checkbox "LLMs distincts" lorsque modelSelectionMode === "auto"
$autoSelectEndAnchor = @'
                  <option value="auto">{tDb("arena.model_mode_auto", t.modelModeAuto)}</option>
                  <option value="manual">{tDb("arena.model_mode_manual", t.modelModeManual)}</option>
                </select>
'@ -replace "`r`n", "`n"

$distinctCheckboxBlock = @'
                  <option value="auto">{tDb("arena.model_mode_auto", t.modelModeAuto)}</option>
                  <option value="manual">{tDb("arena.model_mode_manual", t.modelModeManual)}</option>
                </select>

                {modelSelectionMode === "auto" && (
                  <div className="flex items-center gap-2 pt-1">
                    <input
                      id="distinctLlmsOnly"
                      type="checkbox"
                      checked={distinctLlmsOnly}
                      onChange={(e) => setDistinctLlmsOnly(e.target.checked)}
                      disabled={running}
                      className="h-4 w-4 rounded border-slate-700 bg-slate-950 text-indigo-600"
                    />
                    <label htmlFor="distinctLlmsOnly" className="text-xs text-slate-300 cursor-pointer">
                      {tDb("arena.distinct_llms_label", "LLMs distincts")}
                    </label>
                  </div>
                )}
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($autoSelectEndAnchor) -and -not $homeRaw.Contains('id="distinctLlmsOnly"')) {
  $homeRaw = $homeRaw.Replace($autoSelectEndAnchor, $distinctCheckboxBlock)
}

# 1d. Envoyer distinctLlmsOnly dans callStep
$callStepAnchor = "        modelSelectionMode,"
if ($homeRaw.Contains($callStepAnchor) -and -not $homeRaw.Contains("        distinctLlmsOnly,")) {
  $homeRaw = $homeRaw.Replace($callStepAnchor, $callStepAnchor + "`n" + "        distinctLlmsOnly,")
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (checkbox LLMs distincts + scoring pondere)." -ForegroundColor Green

# 2. Mettre a jour src/app/api/debate/route.ts pour prendre en compte distinctLlmsOnly
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$destAnchor = "      modelSelectionMode,"
if ($routeRaw.Contains($destAnchor) -and -not $routeRaw.Contains("      distinctLlmsOnly,")) {
  $routeRaw = $routeRaw.Replace($destAnchor, $destAnchor + "`n" + "      distinctLlmsOnly,")
}

$oldPoolBlock = @'
    const liveFreePool = isManual
      ? []
      : await discoverLiveOpenRouterFreeModels(openrouterKey, count);

    const resolvedModels: string[] =
      isManual && Array.isArray(selectedModels)
        ? Array.from({ length: count }, (_, i) =>
            typeof selectedModels[i] === "string" && selectedModels[i].trim()
              ? selectedModels[i].trim()
              : "openrouter/free"
          )
        : Array.from(
            { length: count },
            (_, i) => liveFreePool[i % liveFreePool.length] || "openrouter/free"
          );
'@ -replace "`r`n", "`n"

$newPoolBlock = @'
    const enforceDistinct = !isManual && Boolean(distinctLlmsOnly);
    const liveFreePool = isManual
      ? []
      : await discoverLiveOpenRouterFreeModels(openrouterKey, Math.max(count + 2, 6));

    const resolvedModels: string[] =
      isManual && Array.isArray(selectedModels)
        ? Array.from({ length: count }, (_, i) =>
            typeof selectedModels[i] === "string" && selectedModels[i].trim()
              ? selectedModels[i].trim()
              : "openrouter/free"
          )
        : (() => {
            if (!enforceDistinct || liveFreePool.length === 0) {
              return Array.from(
                { length: count },
                (_, i) => liveFreePool[i % liveFreePool.length] || "openrouter/free"
              );
            }
            const chosen: string[] = [];
            for (const candidate of liveFreePool) {
              if (!chosen.includes(candidate)) {
                chosen.push(candidate);
              }
              if (chosen.length === count) break;
            }
            while (chosen.length < count) {
              chosen.push(liveFreePool[chosen.length % liveFreePool.length] || "openrouter/free");
            }
            return chosen;
          })();
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($oldPoolBlock)) {
  $routeRaw = $routeRaw.Replace($oldPoolBlock, $newPoolBlock)
}

# Eviter que l'orchestrateur auto n'utilise un modele deja affecte aux participants si enforceDistinct est actif
$orchAutoAnchor = "      const geminiModels = await getGeminiModels();"
$orchDistinctGuard = @'
      const usedModelsSet = new Set(resolvedModels.map((m) => m.trim()));
      const geminiModelsAll = await getGeminiModels();
      const geminiModels = enforceDistinct
        ? geminiModelsAll.filter((m) => !usedModelsSet.has(m) && !usedModelsSet.has(`google/${m}`))
        : geminiModelsAll;
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($orchAutoAnchor) -and -not $routeRaw.Contains("usedModelsSet")) {
  $routeRaw = $routeRaw.Replace($orchAutoAnchor, $orchDistinctGuard)
}

$orFallbackAnchor = '            model: "openrouter/free",'
$orFallbackReplacement = @'
            model: (() => {
              if (!enforceDistinct) return "openrouter/free";
              const unused = liveFreePool.find((m) => !usedModelsSet.has(m));
              return unused || "openrouter/free";
            })(),
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($orFallbackAnchor) -and -not $routeRaw.Contains("const unused = liveFreePool.find")) {
  $routeRaw = $routeRaw.Replace($orFallbackAnchor, $orFallbackReplacement)
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour pour enforceDistinct." -ForegroundColor Green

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