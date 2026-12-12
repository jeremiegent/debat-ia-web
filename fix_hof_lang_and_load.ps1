$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Corriger la combo de langue (Français / Español) dans Hall of Fame en UTF-8 sans BOM
if (Test-Path $hofPath) {
  $hofRaw = [System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)
  $hofFixed = $hofRaw -replace "FranÃ§ais", "Français" -replace "EspaÃ±ol", "Español"
  [System.IO.File]::WriteAllText($hofPath, $hofFixed, $utf8NoBom)
  Write-Host "Mis a jour en UTF-8 sans BOM : $hofPath" -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $hofPath"
}

# 2. Ameliorer le diagnostic d'erreur reseau lors du chargement d'un ancien debat dans src/app/page.tsx
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $oldCatch = '    } catch {\n      setErrorMsg("Erreur réseau.");\n    }'
  $newCatch = '    } catch (err: unknown) {\n      const detail = err instanceof Error ? err.message : "Erreur réseau inconnue.";\n      setErrorMsg(`Erreur chargement débat : ${detail}`);\n    }'
  if ($pageRaw.Contains($oldCatch)) {
    $pageFixed = $pageRaw.Replace($oldCatch, $newCatch)
    [System.IO.File]::WriteAllText($pagePath, $pageFixed, $utf8NoBom)
    Write-Host "Diagnostic chargement debat ajoute dans : $pagePath" -ForegroundColor Green
  } else {
    Write-Host "Bloc catch deja modifie ou different dans : $pagePath" -ForegroundColor Yellow
  }
} else {
  Write-Warning "Fichier introuvable : $pagePath"
}