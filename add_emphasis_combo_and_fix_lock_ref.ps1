$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

foreach ($p in @($homePath, $routePath)) {
  if (-not (Test-Path $p)) {
    throw "Fichier introuvable : $p"
  }
}

# 1. Mettre a jour src/app/page.tsx : combo emphase 1..10 (tous modes) avec tDb + ref de verrouillage immediate
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$homeRaw = $homeRaw.Replace(
  'import { useEffect, useState } from "react";',
  'import { useEffect, useRef, useState } from "react";'
)
$homeRaw = $homeRaw.Replace(
  'import { useCallback, useEffect, useState } from "react";',
  'import { useCallback, useEffect, useRef, useState } from "react";'
)

$stateAnchor = '  const [lockedSessionParticipants, setLockedSessionParticipants] = useState<string[]>([]);'
$emphasisAndRefsBlock = @'
  const [lockedSessionParticipants, setLockedSessionParticipants] = useState<string[]>([]);
  const [emphasisLevel, setEmphasisLevel] = useState<number>(5);
  const lockedSessionOrchestratorRef = useRef<string | null>(null);
  const lockedSessionParticipantsRef = useRef<string[]>([]);
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($stateAnchor) -and -not $homeRaw.Contains("emphasisLevel")) {
  $homeRaw = $homeRaw.Replace($stateAnchor, $emphasisAndRefsBlock)
}

# Reinitialisation des verrous et refs en debut de session
$resetAnchor = '    setLockedSessionParticipants([]);'
$resetWithRefs = @'
    setLockedSessionParticipants([]);
    lockedSessionOrchestratorRef.current = null;
    lockedSessionParticipantsRef.current = [];
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($resetAnchor) -and -not $homeRaw.Contains("lockedSessionOrchestratorRef.current = null;")) {
  $homeRaw = $homeRaw.Replace($resetAnchor, $resetWithRefs)
}

# Mettre a jour les refs quand l'orchestrateur ou les participants sont figes
$orchLockLine = '        setLockedSessionOrchestrator((prev: string | null) => prev || lockedOrch);'
$orchLockWithRef = @'
        if (!lockedSessionOrchestratorRef.current) {
          lockedSessionOrchestratorRef.current = lockedOrch;
        }
        setLockedSessionOrchestrator((prev: string | null) => prev || lockedOrch);
'@ -replace "`r`n", "`n"
if ($homeRaw.Contains($orchLockLine) -and -not $homeRaw.Contains("lockedSessionOrchestratorRef.current = lockedOrch;")) {
  $homeRaw = $homeRaw.Replace($orchLockLine, $orchLockWithRef)
}

$partFramingLine = '          setLockedSessionParticipants((prev) => (prev.length > 0 ? prev : cleanParts));'
$partFramingWithRef = @'
          if (lockedSessionParticipantsRef.current.length === 0) {
            lockedSessionParticipantsRef.current = [...cleanParts];
          }
          setLockedSessionParticipants((prev) => (prev.length > 0 ? prev : cleanParts));
'@ -replace "`r`n", "`n"
if ($homeRaw.Contains($partFramingLine) -and -not $homeRaw.Contains("lockedSessionParticipantsRef.current = [...cleanParts];")) {
  $homeRaw = $homeRaw.Replace($partFramingLine, $partFramingWithRef)
}

$dialogueLockLine = @'
              setLockedSessionParticipants((prev: string[]) => {
                const next = [...prev];
                if (!next[pIdx]) {
                  next[pIdx] = cleanModel;
                }
                return next;
              });
'@ -replace "`r`n", "`n"
$dialogueLockWithRef = @'
              if (!lockedSessionParticipantsRef.current[pIdx]) {
                lockedSessionParticipantsRef.current[pIdx] = cleanModel;
              }
              setLockedSessionParticipants((prev: string[]) => {
                const next = [...prev];
                if (!next[pIdx]) {
                  next[pIdx] = cleanModel;
                }
                return next;
              });
'@ -replace "`r`n", "`n"
if ($homeRaw.Contains($dialogueLockLine) -and -not $homeRaw.Contains("lockedSessionParticipantsRef.current[pIdx] = cleanModel;")) {
  $homeRaw = $homeRaw.Replace($dialogueLockLine, $dialogueLockWithRef)
}

$turn1LockLine = @'
              setLockedSessionParticipants((prev) => {
                const next = [...prev];
                next[card.index] = next[card.index] || res.modelUsed.trim();
                return next;
              });
'@ -replace "`r`n", "`n"
$turn1LockWithRef = @'
              if (!lockedSessionParticipantsRef.current[card.index]) {
                lockedSessionParticipantsRef.current[card.index] = res.modelUsed.trim();
              }
              setLockedSessionParticipants((prev) => {
                const next = [...prev];
                next[card.index] = next[card.index] || res.modelUsed.trim();
                return next;
              });
'@ -replace "`r`n", "`n"
if ($homeRaw.Contains($turn1LockLine) -and -not $homeRaw.Contains("lockedSessionParticipantsRef.current[card.index] = res.modelUsed.trim();")) {
  $homeRaw = $homeRaw.Replace($turn1LockLine, $turn1LockWithRef)
}

# Envoyer emphasisLevel et les refs synchronisees dans callStep
$callStepSendAnchor = @'
        lockedOrchestratorModel: lockedSessionOrchestrator,
        lockedParticipantModels: lockedSessionParticipants,
'@ -replace "`r`n", "`n"
$callStepSendWithRefsAndEmphasis = @'
        emphasisLevel,
        lockedOrchestratorModel: lockedSessionOrchestratorRef.current || lockedSessionOrchestrator,
        lockedParticipantModels:
          lockedSessionParticipantsRef.current.length > 0
            ? lockedSessionParticipantsRef.current
            : lockedSessionParticipants,
'@ -replace "`r`n", "`n"
if ($homeRaw.Contains($callStepSendAnchor)) {
  $homeRaw = $homeRaw.Replace($callStepSendAnchor, $callStepSendWithRefsAndEmphasis)
}

# Ajouter la combo 1..10 d'emphase disponible dans tous les modes (debat et duel) avec traduction dynamique tDb
$distinctCheckboxEnd = @'
                    <label htmlFor="distinctLlmsOnly" className="text-xs text-slate-300 cursor-pointer">
                      {tDb("arena.distinct_llms_label", "LLMs distincts")}
                    </label>
                  </div>
                )}
'@ -replace "`r`n", "`n"

$emphasisComboBlock = @'
                    <label htmlFor="distinctLlmsOnly" className="text-xs text-slate-300 cursor-pointer">
                      {tDb("arena.distinct_llms_label", "LLMs distincts")}
                    </label>
                  </div>
                )}

                <div className="pt-2">
                  <label htmlFor="emphasisLevelSelect" className="block text-xs text-slate-400 mb-1">
                    {tDb("arena.emphasis_label", "Emphase / verve des participants (1 à 10)")}
                  </label>
                  <select
                    id="emphasisLevelSelect"
                    value={emphasisLevel}
                    onChange={(e) => setEmphasisLevel(Number(e.target.value) || 5)}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
                  >
                    <option value={1}>{tDb("arena.emphasis_opt_1", "1 — Courtois, poli et très compréhensif")}</option>
                    <option value={2}>{tDb("arena.emphasis_opt_2", "2 — Bienveillant et diplomate")}</option>
                    <option value={3}>{tDb("arena.emphasis_opt_3", "3 — Posé et conciliant")}</option>
                    <option value={4}>{tDb("arena.emphasis_opt_4", "4 — Mesuré mais ferme")}</option>
                    <option value={5}>{tDb("arena.emphasis_opt_5", "5 — Équilibré et direct")}</option>
                    <option value={6}>{tDb("arena.emphasis_opt_6", "6 — Soutenu et offensif sur les idées")}</option>
                    <option value={7}>{tDb("arena.emphasis_opt_7", '7 — Tranchant ("Votre point de vue suggère que... et donc...")')}</option>
                    <option value={8}>{tDb("arena.emphasis_opt_8", '8 — Incisif ("Cet argument ne tient pas la route, car...")')}</option>
                    <option value={9}>{tDb("arena.emphasis_opt_9", "9 — Très percutant et sans concession sur la logique")}</option>
                    <option value={10}>{tDb("arena.emphasis_opt_10", "10 — Virulent et destructeur des thèses (sans impolitesse)")}</option>
                  </select>
                </div>
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($distinctCheckboxEnd) -and -not $homeRaw.Contains('id="emphasisLevelSelect"')) {
  $homeRaw = $homeRaw.Replace($distinctCheckboxEnd, $emphasisComboBlock)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (combo emphase 1..10 avec tDb + refs de verrouillage)." -ForegroundColor Green

# 2. Mettre a jour src/app/api/debate/route.ts pour appliquer emphasisLevel dans tous les modes
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$routeDestAnchor = "      lockedParticipantModels,"
if ($routeRaw.Contains($routeDestAnchor) -and -not $routeRaw.Contains("      emphasisLevel,")) {
  $routeRaw = $routeRaw.Replace($routeDestAnchor, $routeDestAnchor + "`n" + "      emphasisLevel,")
}

$emphasisHelperAnchor = '    const isDialogueMode = mode === "dialogue";'
$emphasisHelperBlock = @'
    const isDialogueMode = mode === "dialogue";
    const clampedEmphasis = Math.min(10, Math.max(1, Number(emphasisLevel) || 5));
    const emphasisRule = (() => {
      if (clampedEmphasis <= 2) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Be courteous, polite, warm, and empathetic. Acknowledge the opponent's perspective respectfully before offering your nuance.`;
      }
      if (clampedEmphasis <= 4) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Keep a calm, measured, and constructive tone while firmly defending your position.`;
      }
      if (clampedEmphasis <= 6) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Use a direct, clear, and engaging tone with firm argumentative pushback.`;
      }
      if (clampedEmphasis <= 8) {
        return `EMPHASIS LEVEL (${clampedEmphasis}/10): Be incisive, sharp, and hard-hitting on flaws in the opponent's reasoning (e.g., pointing out weak premises or logical leaps like "Cet argument ne tient pas la route, car..." or "Votre point de vue suggère que... et donc..."), while remaining strictly respectful and free of insults or profanity.`;
      }
      return `EMPHASIS LEVEL (${clampedEmphasis}/10): Be fiercely incisive, relentless, and rhetorically devastating against weak arguments and logical fallacies (e.g., dismantling flaws directly with sharp rhetorical force without insults, slurs, or rudeness; never be impolite or abusive toward the person).`;
    })();
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($emphasisHelperAnchor) -and -not $routeRaw.Contains("clampedEmphasis")) {
  $routeRaw = $routeRaw.Replace($emphasisHelperAnchor, $emphasisHelperBlock)
}

$dialogueSysAnchor = "RULES FOR DIALOGUE PROGRESSION:"
if ($routeRaw.Contains($dialogueSysAnchor) -and -not $routeRaw.Contains('${emphasisRule}' + "`n" + 'RULES FOR DIALOGUE PROGRESSION:')) {
  $routeRaw = $routeRaw.Replace($dialogueSysAnchor, '${emphasisRule}' + "`n" + $dialogueSysAnchor)
}

$debateTurn1Anchor = '      const sys = `${langRule}\nYou are ${p.label} (${p.role}). ${p.angle}\nWrite a clear, structured initial position (3-4 short paragraphs) in ${langName}.`;'
$debateTurn1New = '      const sys = `${langRule}\n${emphasisRule}\nYou are ${p.label} (${p.role}). ${p.angle}\nWrite a clear, structured initial position (3-4 short paragraphs) in ${langName}.`;'
if ($routeRaw.Contains($debateTurn1Anchor)) {
  $routeRaw = $routeRaw.Replace($debateTurn1Anchor, $debateTurn1New)
}

$debateTurn2Anchor = '      const sys = `${langRule}\nYou are ${p.label} (${p.role}). ${p.angle}\nRespond directly to the orchestrator''s critical follow-up and challenge the other participants'' arguments in ${langName} (2-3 short paragraphs).`;'
$debateTurn2New = '      const sys = `${langRule}\n${emphasisRule}\nYou are ${p.label} (${p.role}). ${p.angle}\nRespond directly to the orchestrator''s critical follow-up and challenge the other participants'' arguments in ${langName} (2-3 short paragraphs).`;'
if ($routeRaw.Contains($debateTurn2Anchor)) {
  $routeRaw = $routeRaw.Replace($debateTurn2Anchor, $debateTurn2New)
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour (emphase 1..10 sur tous les modes)." -ForegroundColor Green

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