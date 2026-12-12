$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $pagePath)) {
  Write-Error "Fichier introuvable : $pagePath"
}

$raw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

# 1. Retirer toute declaration de fonction POST accidentelle dans le composant client
$raw = [regex]::Replace($raw, '(?ms)^\s*(?:export\s+)?(?:async\s+)?function\s+POST\s*\([^)]*\)\s*\{.*?\n\}\s*', '')

# 2. Remplacer le snippet injecte precedemment par un appel propre a readJsonSafe(res)
$injectedPattern = '\(await \(async \(\) => \{ const __t = await res\.text\(\); if \(!__t \|\| !__t\.trim\(\)\) throw new Error\("Reponse vide \(HTTP " \+ res\.status \+ "\)"\); return JSON\.parse\(__t\); \}\)\(\)\)'
$raw = [regex]::Replace($raw, $injectedPattern, 'await readJsonSafe(res)')
$raw = [regex]::Replace($raw, 'await\s+res\.json\(\)', 'await readJsonSafe(res)')

# 3. Ajouter readJsonSafe juste apres les imports si absent
if ($raw -notmatch 'async function readJsonSafe') {
  $helperCode = @'

async function readJsonSafe(res: Response): Promise<Record<string, unknown>> {
  const rawText = await res.text();
  if (!rawText || !rawText.trim()) {
    throw new Error(`Réponse vide du serveur (HTTP ${res.status})`);
  }
  try {
    return JSON.parse(rawText) as Record<string, unknown>;
  } catch {
    throw new Error(`Réponse JSON invalide (HTTP ${res.status}) : ${rawText.slice(0, 180)}`);
  }
}
'@

  $importMatches = [regex]::Matches($raw, '(?m)^import\s+.*?;\s*$')
  if ($importMatches.Count -gt 0) {
    $lastMatch = $importMatches[$importMatches.Count - 1]
    $insertPos = $lastMatch.Index + $lastMatch.Length
    $raw = $raw.Substring(0, $insertPos) + $helperCode + $raw.Substring($insertPos)
  } else {
    $raw = $helperCode + "`n" + $raw
  }
}

[System.IO.File]::WriteAllText($pagePath, $raw, $utf8NoBom)
Write-Host "src/app/page.tsx nettoye et ecrit en UTF-8 sans BOM." -ForegroundColor Green