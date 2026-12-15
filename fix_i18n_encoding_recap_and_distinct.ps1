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

$emDash = [char]0x2014
$eacute = [char]0x00E9
$egrave = [char]0x00E8
$agrave = [char]0x00E0

$detDefault = "D${eacute}termin${eacute}e ${agrave} partir de votre sujet au lancement"

$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Corriger la chaine mojibake "DÃ©terminÃ©e Ã  partir de votre sujet au lancement"
$homeRaw = [System.Text.RegularExpressions.Regex]::Replace(
  $homeRaw,
  'D.{0,4}termin.{0,4}e\s+.{0,4}partir\s+de\s+votre\s+sujet\s+au\s+lancement',
  "{tDb(`"arena.auto_classified_hint`", `"$detDefault`")}"
)
# Si deja entoure de guillemets dans un attribut ou texte JSX, nettoyer proprement
$homeRaw = $homeRaw.Replace('"{tDb("arena.auto_classified_hint", "' + $detDefault + '")}"', '{tDb("arena.auto_classified_hint", "' + $detDefault + '")}')

# 2. Ajouter l'encart recapitulatif des choix (participants, theme, orchestrateur, prises de parole)
$recapAnchor = '{distinctWarning && ('
$recapCardBlock = @'
                <div className="mb-3 rounded-lg border border-indigo-800/50 bg-indigo-950/30 px-3.5 py-2.5 text-xs text-slate-200 space-y-1">
                  <div className="font-medium text-indigo-300">
                    {tDb("arena.recap_title", "Configuration de la rencontre")}
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_participants", "Participants")} : </span>
                    <span className="font-medium">
                      {(lockedSessionParticipantsRef.current.length > 0
                        ? lockedSessionParticipantsRef.current
                        : (participants || []).map((p: { id?: string; label?: string }) => p.id || p.label || "").filter(Boolean)
                      ).join(", ") || tDb("arena.recap_auto_pending", "Sélection automatique au lancement")}
                    </span>
                    {" — "}
                    <span className="text-slate-400">{tDb("arena.recap_topic", "Thème")} : </span>
                    <span className="font-medium">{(topic || "").trim() || tDb("arena.recap_topic_random", "Aléatoire / à définir")}</span>
                  </div>
                  <div>
                    <span className="text-slate-400">{tDb("arena.recap_orchestrator", "Orchestrateur")} : </span>
                    <span className="font-medium">
                      {lockedSessionOrchestratorRef.current || orchestratorModelUsed || (orchMode === "manual" ? manualOrchModel : tDb("arena.orch_mode_auto", "Automatique (dynamique)"))}
                    </span>
                    {" — "}
                    <span className="text-slate-400">
                      {tDb("arena.recap_turns", "Chaque participant prendra {n} fois la parole").replace("{n}", String(mode === "dialogue" ? dialogueRounds : (followUpRounds + 1)))}
                    </span>
                  </div>
                </div>
                {distinctWarning && (
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($recapAnchor) -and -not $homeRaw.Contains("arena.recap_title")) {
  $homeRaw = $homeRaw.Replace($recapAnchor, $recapCardBlock)
}

# 3. Verifier apres execution si tous les participants ont utilise le meme LLM alors que distinctLlmsOnly est actif
$sameModelCheckAnchor = '      if (typeof framingRes.distinctWarning === "string" && framingRes.distinctWarning.trim()) {'
$sameModelCheckBlock = @'
      if (typeof framingRes.distinctWarning === "string" && framingRes.distinctWarning.trim()) {
        setDistinctWarning(framingRes.distinctWarning.trim());
      } else if (distinctLlmsOnly && Array.isArray(framingRes.sessionParticipantModels) && framingRes.sessionParticipantModels.length > 1) {
        const uniq = Array.from(new Set(framingRes.sessionParticipantModels.filter((x: unknown): x is string => typeof x === "string" && x.trim().length > 0)));
        if (uniq.length === 1) {
          setDistinctWarning(
            tDb(
              "arena.distinct_single_model_warning",
              "LLMs distincts était coché, mais un seul modèle (" + uniq[0] + ") a été utilisé pour les participants faute d'autre modèle distinct disponible."
            )
          );
        }
      }
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($sameModelCheckAnchor) -and -not $homeRaw.Contains("arena.distinct_single_model_warning")) {
  $homeRaw = $homeRaw.Replace($sameModelCheckAnchor, $sameModelCheckBlock)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (encodage, encart recapitulatif, alerte meme LLM)." -ForegroundColor Green

# 2. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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