$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $routePath)) {
  Write-Error "Fichier introuvable : $routePath"
}

$routeRaw = [System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)

$startMarker = '    if (step === "load") {'
$endMarker = '    if (step === "delete") {'

$startIdx = $routeRaw.IndexOf($startMarker)
$endIdx = $routeRaw.IndexOf($endMarker)

if ($startIdx -ge 0 -and $endIdx -gt $startIdx) {
  $newLoadBlock = @'
    if (step === "load") {
      try {
        if (!debateId) {
          return NextResponse.json({ error: "debateId manquant." }, { status: 400 });
        }

        const { data: debate, error: debateErr } = await supabase
          .from("debates")
          .select("*")
          .eq("id", debateId)
          .single();

        if (debateErr || !debate) {
          return NextResponse.json(
            { error: debateErr?.message || "Débat introuvable ou accès refusé." },
            { status: 404 }
          );
        }

        const normalizedDebate = {
          ...debate,
          domain_id: debate.domain_id || debate.domain || "philosophy-ethics",
          subdomain_id:
            debate.subdomain_id || debate.subdomain || "epistemology-knowledge",
        };

        const { data: messages, error: msgErr } = await supabase
          .from("debate_messages")
          .select("id, round_number, speaker_role, model_used, content, created_at")
          .eq("debate_id", debateId)
          .order("created_at", { ascending: true })
          .order("id", { ascending: true });

        if (msgErr) {
          return NextResponse.json(
            { error: `Impossible de charger les messages du débat : ${msgErr.message}` },
            { status: 500 }
          );
        }

        const { data: evaluations, error: evalErr } = await supabase
          .from("debate_evaluations")
          .select("*")
          .eq("debate_id", debateId);

        if (evalErr) {
          return NextResponse.json(
            { error: `Impossible de charger les évaluations du débat : ${evalErr.message}` },
            { status: 500 }
          );
        }

        return NextResponse.json({
          debate: normalizedDebate,
          messages: messages ?? [],
          evaluations: evaluations ?? [],
        });
      } catch (loadErr: unknown) {
        const msg =
          loadErr instanceof Error ? loadErr.message : "Erreur inattendue lors du chargement.";
        return NextResponse.json({ error: msg }, { status: 500 });
      }
    }

'@

  $routeUpdated = $routeRaw.Substring(0, $startIdx) + $newLoadBlock + $routeRaw.Substring($endIdx)
  [System.IO.File]::WriteAllText($routePath, $routeUpdated, $utf8NoBom)
  Write-Host "Bloc step === 'load' securise dans : $routePath" -ForegroundColor Green
} else {
  Write-Warning "Bornes step === 'load' / step === 'delete' non trouvees dans : $routePath"
}

if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $pageFixed = $pageRaw -replace "RÃ©ponse vide du serveur", "Réponse vide du serveur" -replace "chargement du dÃ©bat", "chargement du débat"
  [System.IO.File]::WriteAllText($pagePath, $pageFixed, $utf8NoBom)
  Write-Host "Messages UTF-8 mis a jour dans : $pagePath" -ForegroundColor Green
}