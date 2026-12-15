$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$profilPath = Join-Path $projectRoot "src\app\profil\page.tsx"
$homePath = Join-Path $projectRoot "src\app\page.tsx"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

foreach ($p in @($profilPath, $homePath, $routePath)) {
  if (-not (Test-Path $p)) {
    throw "Fichier introuvable : $p"
  }
}

# 1. Fiabiliser src/app/profil/page.tsx pour la synchronisation multi-appareils
$profilRaw = ([System.IO.File]::ReadAllText($profilPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$profilRaw = $profilRaw.Replace(
  "import { useEffect, useState } from `"react`";",
  "import { useCallback, useEffect, useState } from `"react`";"
)
$profilRaw = $profilRaw.Replace(
  "  const supabase = createClient();",
  "  const [supabase] = useState(() => createClient());"
)

$oldSyncBlock = @'
  async function syncFromSupabase(accessToken?: string) {
'@ -replace "`r`n", "`n"

$newSyncBlock = @'
  const syncFromSupabase = useCallback(async (accessToken?: string) => {
'@ -replace "`r`n", "`n"

if ($profilRaw.Contains($oldSyncBlock)) {
  $profilRaw = $profilRaw.Replace($oldSyncBlock, $newSyncBlock)
}

$oldSyncEnd = @'
    } finally {
      setLoadingKeys(false);
    }
  }
'@ -replace "`r`n", "`n"

$newSyncEnd = @'
    } finally {
      setLoadingKeys(false);
    }
  }, [supabase]);
'@ -replace "`r`n", "`n"

if ($profilRaw.Contains($oldSyncEnd)) {
  $profilRaw = $profilRaw.Replace($oldSyncEnd, $newSyncEnd)
}

$profilRaw = $profilRaw.Replace(
  "  }, []);",
  "  }, [supabase, syncFromSupabase]);"
)

[System.IO.File]::WriteAllText($profilPath, $profilRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/profil/page.tsx mis a jour (synchro multi-appareils)." -ForegroundColor Green

# 2. Verrouiller l'orchestrateur et les 2 participants d'un duel dans src/app/page.tsx
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$orchUsedAnchor = '  const [orchestratorModelUsed, setOrchestratorModelUsed] = useState<string | null>(null);'
$lockedStatesBlock = @'
  const [orchestratorModelUsed, setOrchestratorModelUsed] = useState<string | null>(null);
  const [lockedDuelOrchestrator, setLockedDuelOrchestrator] = useState<string | null>(null);
  const [lockedDuelParticipants, setLockedDuelParticipants] = useState<string[]>([]);
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($orchUsedAnchor) -and -not $homeRaw.Contains("lockedDuelOrchestrator")) {
  $homeRaw = $homeRaw.Replace($orchUsedAnchor, $lockedStatesBlock)
}

# Reinitialiser les verrous au debut d'un nouveau debat/duel
$startResetAnchor = '    setActiveDebateId(null);'
$startResetBlock = @'
    setActiveDebateId(null);
    setOrchestratorModelUsed(null);
    setLockedDuelOrchestrator(null);
    setLockedDuelParticipants([]);
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($startResetAnchor) -and -not $homeRaw.Contains("setLockedDuelOrchestrator(null)")) {
  $homeRaw = $homeRaw.Replace($startResetAnchor, $startResetBlock)
}

# Capturer et figer les modeles du duel des le framing / premier tour
$framingCaptureAnchor = '      if (typeof framingRes.orchestratorModelUsed === "string" && framingRes.orchestratorModelUsed.trim()) { setOrchestratorModelUsed(framingRes.orchestratorModelUsed.trim()); }'
$framingCaptureBlock = @'
      const lockedOrch = typeof framingRes.orchestratorModelUsed === "string" && framingRes.orchestratorModelUsed.trim()
        ? framingRes.orchestratorModelUsed.trim()
        : null;
      if (lockedOrch) {
        setOrchestratorModelUsed(lockedOrch);
        if (mode === "dialogue") {
          setLockedDuelOrchestrator((prev) => prev || lockedOrch);
        }
      }
      if (Array.isArray(framingRes.duelParticipantModels) && framingRes.duelParticipantModels.length > 0 && mode === "dialogue") {
        const cleanParts = framingRes.duelParticipantModels.filter((m: unknown): m is string => typeof m === "string" && m.trim().length > 0);
        if (cleanParts.length > 0) {
          setLockedDuelParticipants((prev) => (prev.length > 0 ? prev : cleanParts));
        }
      }
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($framingCaptureAnchor) -and -not $homeRaw.Contains("lockedDuelOrchestrator`n")) {
  $homeRaw = $homeRaw.Replace($framingCaptureAnchor, $framingCaptureBlock)
}

# Verrouiller les modeles de duel dans dialogue_reply
$dialogueEntryAnchor = '            collected.push(entry);'
$dialogueLockBlock = @'
            if (typeof replyRes.modelUsed === "string" && replyRes.modelUsed.trim()) {
              setLockedDuelParticipants((prev) => {
                const next = [...prev];
                next[pIdx] = next[pIdx] || replyRes.modelUsed.trim();
                return next;
              });
            }
            collected.push(entry);
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($dialogueEntryAnchor) -and -not $homeRaw.Contains("next[pIdx] = next[pIdx]")) {
  $homeRaw = $homeRaw.Replace($dialogueEntryAnchor, $dialogueLockBlock)
}

# Envoyer lockedDuelOrchestrator et lockedDuelParticipants dans callStep en mode dialogue
$callStepBodyAnchor = '        orchestratorTimeoutMs,'
$callStepLockSend = @'
        orchestratorTimeoutMs,
        lockedOrchestratorModel: mode === "dialogue" ? lockedDuelOrchestrator : null,
        lockedParticipantModels: mode === "dialogue" ? lockedDuelParticipants : null,
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($callStepBodyAnchor) -and -not $homeRaw.Contains("lockedOrchestratorModel:")) {
  $homeRaw = $homeRaw.Replace($callStepBodyAnchor, $callStepLockSend)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (verrouillage orchestrateur et 2 participants en duel)." -ForegroundColor Green

# 3. Respecter lockedOrchestratorModel et lockedParticipantModels dans src/app/api/debate/route.ts
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$routeDestAnchor = "      orchestratorTimeoutMs,"
$routeDestLock = @'
      orchestratorTimeoutMs,
      lockedOrchestratorModel,
      lockedParticipantModels,
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($routeDestAnchor) -and -not $routeRaw.Contains("lockedOrchestratorModel,")) {
  $routeRaw = $routeRaw.Replace($routeDestAnchor, $routeDestLock)
}

$resolvedModelsEndAnchor = @'
            return chosen;
          })();
'@ -replace "`r`n", "`n"

$lockedOverrideBlock = @'
            return chosen;
          })();

    const finalParticipantModels: string[] =
      isDialogueMode && Array.isArray(lockedParticipantModels) && lockedParticipantModels.length > 0
        ? Array.from({ length: count }, (_, i) =>
            typeof lockedParticipantModels[i] === "string" && lockedParticipantModels[i].trim()
              ? lockedParticipantModels[i].trim()
              : resolvedModels[i] || "openrouter/free"
          )
        : resolvedModels;
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($resolvedModelsEndAnchor) -and -not $routeRaw.Contains("finalParticipantModels")) {
  $routeRaw = $routeRaw.Replace($resolvedModelsEndAnchor, $lockedOverrideBlock)
  $routeRaw = $routeRaw.Replace("id: resolvedModels[idx] || `"openrouter/free`"", "id: finalParticipantModels[idx] || `"openrouter/free`"")
}

$askOrchStart = "    async function askOrchestrator("
$lockedOrchGuard = @'
    async function askOrchestrator(
      prompt: string
    ): Promise<{ text: string; modelUsed: string; tokensUsed: number; notice?: string }> {
      if (isDialogueMode && typeof lockedOrchestratorModel === "string" && lockedOrchestratorModel.trim().length > 0) {
        const fixedModel = lockedOrchestratorModel.trim();
        try {
          if (fixedModel.startsWith("gemini")) {
            const res = await withTimeout(
              ai.models.generateContent({ model: fixedModel, contents: prompt }),
              orchTimeout,
              `Orchestrateur verrouille Gemini (${fixedModel})`
            );
            if (res.text) {
              const apiTokens = res.usageMetadata?.totalTokenCount;
              return {
                text: res.text,
                modelUsed: fixedModel,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(prompt, res.text),
              };
            }
          } else {
            const completion = await withTimeout(
              openrouter.chat.completions.create({
                model: fixedModel,
                messages: [{ role: "user", content: prompt }],
              }),
              orchTimeout,
              `Orchestrateur verrouille OpenRouter (${fixedModel})`
            );
            const text = completion.choices[0]?.message?.content;
            if (text) {
              const apiTokens = completion.usage?.total_tokens;
              return {
                text,
                modelUsed: completion.model || fixedModel,
                tokensUsed:
                  typeof apiTokens === "number" && apiTokens > 0
                    ? apiTokens
                    : estimateTokens(prompt, text),
              };
            }
          }
        } catch {
          // Repli vers la chaine standard si le modele verrouille est indisponible sur cet appel
        }
      }
'@ -replace "`r`n", "`n"

$oldAskOrchSig = @'
    async function askOrchestrator(
      prompt: string
    ): Promise<{ text: string; modelUsed: string; tokensUsed: number; notice?: string }> {
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($oldAskOrchSig) -and -not $routeRaw.Contains("Orchestrateur verrouille")) {
  $routeRaw = $routeRaw.Replace($oldAskOrchSig, $lockedOrchGuard)
}

$framingReturnAnchor = '        orchestratorModelUsed: orchRes.modelUsed,'
if ($routeRaw.Contains($framingReturnAnchor) -and -not $routeRaw.Contains("duelParticipantModels:")) {
  $routeRaw = $routeRaw.Replace(
    $framingReturnAnchor,
    $framingReturnAnchor + "`n" + "        duelParticipantModels: isDialogueMode ? finalParticipantModels : undefined,"
  )
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour (verrouillage duel)." -ForegroundColor Green

# 4. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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