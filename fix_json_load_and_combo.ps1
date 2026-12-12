$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Corriger la combo de langue dans Hall of Fame en utilisant les points de code exacts
if (Test-Path $hofPath) {
  $hofRaw = [System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)
  $frOption = "<option value=""fr"">Fran" + [char]0x00E7 + "ais</option>"
  $esOption = "<option value=""es"">Espa" + [char]0x00F1 + "ol</option>"
  $hofFixed = [regex]::Replace($hofRaw, '<option value="fr">[^<]*</option>', $frOption)
  $hofFixed = [regex]::Replace($hofFixed, '<option value="es">[^<]*</option>', $esOption)
  [System.IO.File]::WriteAllText($hofPath, $hofFixed, $utf8NoBom)
  Write-Host "Combo langues mise a jour : $hofPath" -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $hofPath"
}

# 2. Securiser la lecture JSON de openSavedDebate dans src/app/page.tsx pour eviter Unexpected end of JSON input
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $oldJsonBlock = '      const data = await res.json();'
  $newJsonBlock = @'
      const rawBody = await res.text();
      if (!rawBody || !rawBody.trim()) {
        setErrorMsg(`Réponse vide du serveur (HTTP ${res.status}) lors du chargement du débat.`);
        return;
      }
      let data: Record<string, unknown>;
      try {
        data = JSON.parse(rawBody) as Record<string, unknown>;
      } catch {
        setErrorMsg(`Réponse JSON invalide (HTTP ${res.status}) : ${rawBody.slice(0, 180)}`);
        return;
      }
'@

  if ($pageRaw.Contains($oldJsonBlock)) {
    $pageFixed = $pageRaw.Replace($oldJsonBlock, $newJsonBlock)
    [System.IO.File]::WriteAllText($pagePath, $pageFixed, $utf8NoBom)
    Write-Host "Lecture JSON securisee dans : $pagePath" -ForegroundColor Green
  } else {
    Write-Warning "Ligne 'const data = await res.json();' non trouvee dans : $pagePath"
  }
} else {
  Write-Warning "Fichier introuvable : $pagePath"
}