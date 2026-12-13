$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $routePath)) {
  throw "Fichier introuvable : $routePath"
}
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

# 1. Mettre a jour src/app/api/debate/route.ts pour inclure domain/subdomain et remonter evalInsertErr
$routeRaw = ([System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldInsertBlock = @'
        const rowsToInsert = scoredRows.map((row) => ({
          debate_id: debateId,
          user_id: user.id,
          domain_id: resolvedDomainId,
          subdomain_id: resolvedSubdomainId,
          mode: isDialogueMode ? "dialogue" : "debate",
          orchestrator_model: judgeRes.modelUsed || orchRes.modelUsed,
          participant_model: row.participantModel,
          participant_label: row.participantLabel,
          persuasion_score: row.persuasionScore,
          is_winner: maxScore >= 0 && row.persuasionScore === maxScore,
          judge_rationale: row.judgeRationale,
        }));

        await supabase.from("debate_evaluations").delete().eq("debate_id", debateId);
        const { error: evalInsertErr } = await supabase
          .from("debate_evaluations")
          .insert(rowsToInsert);
'@ -replace "`r`n", "`n"

$newInsertBlock = @'
        const rowsToInsert = scoredRows.map((row) => ({
          debate_id: debateId,
          user_id: user.id,
          domain: getDomainLabel(resolvedDomainId),
          subdomain: getSubdomainLabel(resolvedDomainId, resolvedSubdomainId),
          domain_id: resolvedDomainId,
          subdomain_id: resolvedSubdomainId,
          mode: isDialogueMode ? "dialogue" : "debate",
          orchestrator_model: judgeRes.modelUsed || orchRes.modelUsed,
          participant_model: row.participantModel,
          participant_label: row.participantLabel,
          persuasion_score: row.persuasionScore,
          is_winner: maxScore >= 0 && row.persuasionScore === maxScore,
          judge_rationale: row.judgeRationale,
        }));

        await supabase.from("debate_evaluations").delete().eq("debate_id", debateId);
        const { error: evalInsertErr } = await supabase
          .from("debate_evaluations")
          .insert(rowsToInsert);

        if (evalInsertErr) {
          const errDetail = `Erreur insertion debate_evaluations : ${evalInsertErr.message}`;
          combinedNotice = combinedNotice ? `${combinedNotice} | ${errDetail}` : errDetail;
        }
'@ -replace "`r`n", "`n"

if ($routeRaw.Contains($oldInsertBlock)) {
  $routeRaw = $routeRaw.Replace($oldInsertBlock, $newInsertBlock)
} else {
  $routeRaw = $routeRaw.Replace(
    'const { error: evalInsertErr } = await supabase',
    "const { error: evalInsertErr } = await supabase"
  )
}

[System.IO.File]::WriteAllText($routePath, $routeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/api/debate/route.ts mis a jour pour remonter evalInsertErr." -ForegroundColor Green

# 2. Mettre a jour src/app/page.tsx pour afficher l'erreur exacte de persistDebateEvaluation
$homeRaw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$oldPersistBlock = @'
      setScoringStatus(persisted.ok ? "saved" : "error");
    } catch {
      setScoringStatus("error");
    }
'@ -replace "`r`n", "`n"

$newPersistBlock = @'
      if (persisted.ok) {
        setScoringStatus("saved");
      } else {
        setScoringStatus("error");
        const detail = persisted.error || "Echec persistance evaluation";
        setErrorMsg((prev) => prev || `[Scoring RPC] ${detail}`);
      }
    } catch (err) {
      setScoringStatus("error");
      const detail = err instanceof Error ? err.message : String(err);
      setErrorMsg((prev) => prev || `[Scoring] ${detail}`);
    }
'@ -replace "`r`n", "`n"

if ($homeRaw.Contains($oldPersistBlock)) {
  $homeRaw = $homeRaw.Replace($oldPersistBlock, $newPersistBlock)
}

[System.IO.File]::WriteAllText($homePath, $homeRaw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour pour afficher le detail d'erreur scoring." -ForegroundColor Green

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