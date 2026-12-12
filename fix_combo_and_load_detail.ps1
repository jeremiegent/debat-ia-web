$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Corriger la combo de langue dans Hall of Fame via regex UTF-8 propre
if (Test-Path $hofPath) {
  $hofRaw = [System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)
  $hofFixed = [regex]::Replace($hofRaw, '<option value="fr">[^<]*</option>', '<option value="fr">Français</option>')
  $hofFixed = [regex]::Replace($hofFixed, '<option value="es">[^<]*</option>', '<option value="es">Español</option>')
  [System.IO.File]::WriteAllText($hofPath, $hofFixed, $utf8NoBom)
  Write-Host "Combo langues mise a jour en UTF-8 sans BOM : $hofPath" -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $hofPath"
}

# 2. Remplacer le bloc catch de openSavedDebate dans src/app/page.tsx par un diagnostic explicite
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $targetAnchor = 'setParticipants(\n          Array.from(map.values()).sort((a, b) => a.index - b.index)\n        );\n      }\n    } catch {\n      setErrorMsg("Erreur réseau.");\n    }'
  $replacementAnchor = 'setParticipants(\n          Array.from(map.values()).sort((a, b) => a.index - b.index)\n        );\n      }\n    } catch (err: unknown) {\n      const detail = err instanceof Error ? err.message : String(err ?? "Erreur inconnue");\n      setErrorMsg(`Erreur chargement débat : ${detail}`);\n    }'

  if ($pageRaw.Contains($targetAnchor)) {
    $pageFixed = $pageRaw.Replace($targetAnchor, $replacementAnchor)
    [System.IO.File]::WriteAllText($pagePath, $pageFixed, $utf8NoBom)
    Write-Host "Bloc catch de openSavedDebate mis a jour dans : $pagePath" -ForegroundColor Green
  } else {
    $pageRegexFixed = [regex]::Replace(
      $pageRaw,
      'catch\s*\{\s*setErrorMsg\("Erreur r[^"]*"\);\s*\}',
      'catch (err: unknown) { const detail = err instanceof Error ? err.message : String(err ?? "Erreur inconnue"); setErrorMsg(`Erreur chargement débat : ${detail}`); }',
      1
    )
    if ($pageRegexFixed -ne $pageRaw) {
      [System.IO.File]::WriteAllText($pagePath, $pageRegexFixed, $utf8NoBom)
      Write-Host "Bloc catch mis a jour via regex dans : $pagePath" -ForegroundColor Green
    } else {
      Write-Warning "Bloc catch non trouve dans : $pagePath"
    }
  }
} else {
  Write-Warning "Fichier introuvable : $pagePath"
}