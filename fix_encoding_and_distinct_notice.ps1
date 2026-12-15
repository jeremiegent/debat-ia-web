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

$opt1 = "1 $emDash Courtois, poli et tr${egrave}s compr${eacute}hensif"
$opt2 = "2 $emDash Bienveillant et diplomate"
$opt3 = "3 $emDash Pos${eacute} et conciliant"
$opt4 = "4 $emDash Mesur${eacute} mais ferme"
$opt5 = "5 $emDash ${Eacute}quilibr${eacute} et direct"
$opt6 = "6 $emDash Soutenu et offensif sur les id${eacute}es"
$opt7 = "7 $emDash Tranchant (`"Votre point de vue sugg${egrave}re que... et donc...`")"
$opt8 = "8 $emDash Incisif (`"Cet argument ne tient pas la route, car...`")"
$opt9 = "9 $emDash Tr${egrave}s percutant et sans concession sur la logique"
$opt10 = "10 $emDash Virulent et destructeur des th${egrave}ses (sans impolitesse)"
$empLabel = "Emphase / verve des participants (1 ${agrave} 10)"

# 1. Mettre a jour src/app/page.tsx : libelles sains sans mojibake + alerte si LLMs distincts insuffisants
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$distinctAlertAnchor = '  const [lockedSessionParticipants, setLockedSessionParticipants] = useState<string[]>([]);'
$distinctAlertState = @'
  const [lockedSessionParticipants, setLockedSessionParticipants] = useState<string[]>([]);
  const [distinctWarning, setDistinctWarning] = useState<string | null>(null);
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($distinctAlertAnchor) -and -not $homeRaw.Contains("distinctWarning")) {
  $homeRaw = $homeRaw.Replace($distinctAlertAnchor, $distinctAlertState)
}

$homeRaw = $homeRaw.Replace("    setLockedSessionParticipants([]);", "    setLockedSessionParticipants([]);`n    setDistinctWarning(null);")

$framingNoticeAnchor = '      if (typeof framingRes.notice === "string" && framingRes.notice.trim()) {'
$framingDistinctCheck = @'
      if (typeof framingRes.distinctWarning === "string" && framingRes.distinctWarning.trim()) {
        setDistinctWarning(framingRes.distinctWarning.trim());
      }
      if (typeof framingRes.notice === "string" && framingRes.notice.trim()) {
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($framingNoticeAnchor) -and -not $homeRaw.Contains("framingRes.distinctWarning")) {
  $homeRaw = $homeRaw.Replace($framingNoticeAnchor, $framingDistinctCheck)
}

# Remplacer le bloc select emphase existant pour garantir un encodage propre
$selectStartMarker = '<select' + "`n" + '                    id="emphasisLevelSelect"'
$selectEndMarker = '                  </select>'
$startIdx = $homeRaw.IndexOf($selectStartMarker)
$endIdx = $homeRaw.IndexOf($selectEndMarker, [Math]::Max(0, $startIdx))

if ($startIdx -ge 0 -and $endIdx -gt $startIdx) {
  $beforeSelect = $homeRaw.Substring(0, $startIdx)
  $afterSelect = $homeRaw.Substring($endIdx + $selectEndMarker.Length)
  $cleanSelect = @"
<select
                    id="emphasisLevelSelect"
                    value={emphasisLevel}
                    onChange={(e) => setEmphasisLevel(Number(e.target.value) || 5)}
                    disabled={running}
                    className="w-full rounded-lg bg-slate-950/90 border border-slate-800 px-3 py-2 text-sm"
                  >
                    <option value={1}>{tDb("arena.emphasis_opt_1", "$opt1")}</option>
                    <option value={2}>{tDb("arena.emphasis_opt_2", "$opt2")}</option>
                    <option value={3}>{tDb("arena.emphasis_opt_3", "$opt3")}</option>
                    <option value={4}>{tDb("arena.emphasis_opt_4", "$opt4")}</option>
                    <option value={5}>{tDb("arena.emphasis_opt_5", "$opt5")}</option>
                    <option value={6}>{tDb("arena.emphasis_opt_6", "$opt6")}</option>
                    <option value={7}>{tDb("arena.emphasis_opt_7", "$opt7")}</option>
                    <option value={8}>{tDb("arena.emphasis_opt_8", "$opt8")}</option>
                    <option value={9}>{tDb("arena.emphasis_opt_9", "$opt9")}</option>
                    <option value={10}>{tDb("arena.emphasis_opt_10", "$opt10")}</option>
                  </select>
"@
  $homeRaw = $beforeSelect + $cleanSelect + $afterSelect
}

# Corriger le label de la combo emphase si present
$homeRaw = [System.Text.RegularExpressions.Regex]::Replace(
  $homeRaw,
  '\{tDb\("arena\.emphasis_label",\s*"[^"]*"\)\}',
  "{tDb(`"arena.emphasis_label`", `"$empLabel`")}"
)

# Afficher distinctWarning s'il est present
$framingDisplayAnchor = '{framing && ('
$distinctWarningBanner = @'
                {distinctWarning && (
                  <div className="mb-3 rounded-lg border border-amber-700/60 bg-amber-950/40 px-3 py-2 text-xs text-amber-200">
                    {distinctWarning}
                  </div>
                )}
                {framing && (
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($framingDisplayAnchor) -and -not $homeRaw.Contains("{distinctWarning && (")) {
  $homeRaw = $homeRaw.Replace($framingDisplayAnchor, $distinctWarningBanner)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (encodage propre + alerte LLMs distincts)." -ForegroundColor Green

# 2. Mettre a jour src/app/api/debate/route.ts pour signaler si LLMs distincts n'a pas assez de modeles distincts
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$distinctCheckAnchor = '    const enforceDistinct = !isManual && Boolean(distinctLlmsOnly);'
$distinctCheckBlock = @'
    const enforceDistinct = !isManual && Boolean(distinctLlmsOnly);
    let distinctWarning: string | null = null;
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($distinctCheckAnchor) -and -not $routeRaw.Contains("let distinctWarning:")) {
  $routeRaw = $routeRaw.Replace($distinctCheckAnchor, $distinctCheckBlock)
}

$chosenLoopAnchor = '            while (chosen.length < count) {'
$chosenWarningBlock = @'
            const uniqueCount = chosen.length;
            if (uniqueCount < count) {
              distinctWarning =
                `LLMs distincts actif : seulement ${uniqueCount} LLM(s) distinct(s) disponible(s) pour ${count} participant(s) ; certains tours réutilisent le même modèle.`;
            }
            while (chosen.length < count) {
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($chosenLoopAnchor) -and -not $routeRaw.Contains("const uniqueCount = chosen.length;")) {
  $routeRaw = $routeRaw.Replace($chosenLoopAnchor, $chosenWarningBlock)
}

$routeFramingRetAnchor = '        sessionParticipantModels: finalParticipantModels,'
if ($routeRaw.Contains($routeFramingRetAnchor) -and -not $routeRaw.Contains("        distinctWarning,")) {
  $routeRaw = $routeRaw.Replace(
    $routeFramingRetAnchor,
    $routeFramingRetAnchor + "`n" + "        distinctWarning,"
  )
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour (message explicite si un seul LLM distinct)." -ForegroundColor Green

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