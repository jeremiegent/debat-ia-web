$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $pagePath)) {
  Write-Error "Fichier introuvable : $pagePath"
}

$raw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

# 1. Restaurer un await res.json() propre dans deleteDebate (deuxieme occurrence eventuelle)
$deleteTarget = @'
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
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur lors de la suppression.");
'@

$deleteReplacement = @'
      const data = await res.json();
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur lors de la suppression.");
'@

if ($raw.Contains($deleteTarget)) {
  $raw = $raw.Replace($deleteTarget, $deleteReplacement)
  Write-Host "Bloc deleteDebate restaure." -ForegroundColor Green
}

# 2. Corriger le typage de la reponse JSON dans openSavedDebate
$loadTarget = @'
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
      if (!res.ok) {
        setErrorMsg(data.error || "Erreur de chargement.");
        return;
      }

      const loadedDebate: DebateRecord = data.debate || item;
      const msgs: StoredMessage[] = data.messages || [];
      const evals: EvaluationResultItem[] = data.evaluations || [];
'@

$loadReplacement = @'
      interface LoadDebateResponse {
        error?: string;
        debate?: DebateRecord;
        messages?: StoredMessage[];
        evaluations?: EvaluationResultItem[];
      }

      const rawBody = await res.text();
      if (!rawBody || !rawBody.trim()) {
        setErrorMsg(`Réponse vide du serveur (HTTP ${res.status}) lors du chargement du débat.`);
        return;
      }

      let data: LoadDebateResponse;
      try {
        data = JSON.parse(rawBody) as LoadDebateResponse;
      } catch {
        setErrorMsg(`Réponse JSON invalide (HTTP ${res.status}) : ${rawBody.slice(0, 180)}`);
        return;
      }

      if (!res.ok) {
        setErrorMsg(data.error || `Erreur de chargement (HTTP ${res.status}).`);
        return;
      }

      const loadedDebate: DebateRecord = data.debate ?? item;
      const msgs: StoredMessage[] = Array.isArray(data.messages) ? data.messages : [];
      const evals: EvaluationResultItem[] = Array.isArray(data.evaluations) ? data.evaluations : [];
'@

if ($raw.Contains($loadTarget)) {
  $raw = $raw.Replace($loadTarget, $loadReplacement)
  Write-Host "Typage LoadDebateResponse applique dans openSavedDebate." -ForegroundColor Green
} else {
  Write-Warning "Bloc openSavedDebate attendu non trouve exactement ; verifier src/app/page.tsx."
}

[System.IO.File]::WriteAllText($pagePath, $raw, $utf8NoBom)
Write-Host "Enregistre en UTF-8 sans BOM : $pagePath" -ForegroundColor Green