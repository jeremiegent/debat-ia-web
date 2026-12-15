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

# 1. Verrouiller strictement index 0 et index 1 des leur premiere reponse en mode dialogue dans src/app/page.tsx
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldDialogueLock = @'
            if (typeof replyRes.modelUsed === "string" && replyRes.modelUsed.trim()) {
              setLockedSessionParticipants((prev) => {
                const next = [...prev];
                next[pIdx] = next[pIdx] || replyRes.modelUsed.trim();
                return next;
              });
            }
'@ -replace "`r`n", "`n"

$newDialogueLock = @'
            if (typeof replyRes.modelUsed === "string" && replyRes.modelUsed.trim()) {
              const cleanModel = replyRes.modelUsed.trim();
              setLockedSessionParticipants((prev: string[]) => {
                const next = [...prev];
                if (!next[pIdx]) {
                  next[pIdx] = cleanModel;
                }
                return next;
              });
            }
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($oldDialogueLock)) {
  $homeRaw = $homeRaw.Replace($oldDialogueLock, $newDialogueLock)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour (verrouillage strict index 0/1 en duel)." -ForegroundColor Green

# 2. Forcer l'usage de lockedParticipantModels[idx] et structurer le rappel des arguments / contre-arguments dans route.ts
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldFinalParts = @'
    const finalParticipantModels: string[] =
      Array.isArray(lockedParticipantModels) && lockedParticipantModels.length > 0
        ? Array.from({ length: count }, (_, i) =>
            typeof lockedParticipantModels[i] === "string" && lockedParticipantModels[i].trim()
              ? lockedParticipantModels[i].trim()
              : resolvedModels[i] || "openrouter/free"
          )
        : resolvedModels;
'@ -replace "`r`n", "`n"

$newFinalParts = @'
    const finalParticipantModels: string[] = Array.from({ length: count }, (_, i) => {
      const lockedVal =
        Array.isArray(lockedParticipantModels) && typeof lockedParticipantModels[i] === "string"
          ? lockedParticipantModels[i].trim()
          : "";
      if (lockedVal) return lockedVal;
      return resolvedModels[i] || "openrouter/free";
    });
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($oldFinalParts)) {
  $routeRaw = $routeRaw.Replace($oldFinalParts, $newFinalParts)
}

$oldDialogueMsgBlock = @'
      const sys = `${langRule}
You are ${p.label} in a live AI dialogue. ${p.angle}
STRICT CONSTRAINT: Reply in AT MOST 2 SHORT SENTENCES. Direct, incisive, conversational, no bullet points or preambles.`;

      const msg = `Theme: "${topicRef}"\nFraming: ${framing}\nConversation so far:\n${historyStr || "(Opening reply)"}\nYour reply (strictly max 2 short sentences):`;
'@ -replace "`r`n", "`n"

$newDialogueMsgBlock = @'
      const transcriptList = Array.isArray(transcript)
        ? (transcript as Array<{ speaker?: string; participantIndex?: number; text?: string }>)
        : [];
      const ownPriorArgs = transcriptList
        .filter((item) => item.participantIndex === idx && typeof item.text === "string" && item.text.trim())
        .map((item) => item.text!.trim());
      const opponentCounterArgs = transcriptList
        .filter((item) => item.participantIndex !== idx && item.participantIndex !== undefined && typeof item.text === "string" && item.text.trim())
        .map((item) => item.text!.trim());

      const ownHistoryText =
        ownPriorArgs.length > 0
          ? ownPriorArgs.map((arg, k) => `- Turn ${k + 1} (you): ${arg}`).join("\n")
          : "- None yet (first turn for you).";
      const opponentHistoryText =
        opponentCounterArgs.length > 0
          ? opponentCounterArgs.map((arg, k) => `- Opponent reply ${k + 1}: ${arg}`).join("\n")
          : "- None yet.";

      const sys = `${langRule}
You are ${p.label} in a live AI dialogue. ${p.angle}
RULES FOR DIALOGUE PROGRESSION:
1. Never repeat your earlier wording or restate points you already made; advance the argument with a new angle, distinction, or implication.
2. Directly address the opponent's latest counter-arguments rather than talking past them.
3. STRICT CONSTRAINT: Reply in AT MOST 2 SHORT SENTENCES. Direct, incisive, conversational, no bullet points or preambles.`;

      const msg = `Theme: "${topicRef}"
Framing: ${framing}

Your own previous arguments (DO NOT repeat these):
${ownHistoryText}

Opponent's counter-arguments to answer:
${opponentHistoryText}

Full transcript so far:
${historyStr || "(Opening reply)"}

Your next reply (build on your previous stance, answer the opponent's counter-arguments, advance the debate in AT MOST 2 short sentences):`;
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($oldDialogueMsgBlock)) {
  $routeRaw = $routeRaw.Replace($oldDialogueMsgBlock, $newDialogueMsgBlock)
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour (progression dialectique et verrouillage duel)." -ForegroundColor Green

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