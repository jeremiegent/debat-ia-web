$ErrorActionPreference = "Stop"
$ProjectRoot = "C:\debat-ia-web"

function Write-Utf8NoBom {
  param(
    [string]$RelPath,
    [string]$Content
  )
  $FullPath = Join-Path -Path $ProjectRoot -ChildPath $RelPath
  $Parent = Split-Path -Parent $FullPath
  if (-not (Test-Path $Parent)) {
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
  }
  $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
  Write-Host "  [OK] $RelPath" -ForegroundColor Green
}

Write-Host "Restauration complete de src/lib/i18n.ts en UTF-8..." -ForegroundColor Cyan

$i18nCode = @'
export type UiLang = "fr" | "en" | "de" | "es";

export const UI_TEXT: Record<
  UiLang,
  {
    uiLangLabel: string;
    loginSubtitle: string;
    googleBtn: string;
    emailSectionTitle: string;
    emailPlaceholder: string;
    passwordPlaceholder: string;
    forgotPasswordBtn: string;
    resetEmailTitle: string;
    resetEmailSubtitle: string;
    sendResetEmailBtn: string;
    cancelResetBtn: string;
    resetEmailMissingMsg: string;
    resetEmailSentMsg: string;
    loginBtn: string;
    signupBtn: string;
    signupDoneMsg: string;
    connectedAs: string;
    tokensRemainingLabel: string;
    tokensUsedLabel: string;
    docLink: string;
    profileLink: string;
    logout: string;
    historyTitle: string;
    noHistory: string;
    modeDebate: string;
    modeDialogue: string;
    statusLabel: string;
    clickToLoad: string;
    deleteDebateTitle: string;
    newTopicTitle: string;
    modeLabel: string;
    topicPlaceholder: string;
    surpriseBtn: string;
    surpriseTopics: string[];
    autoClassifyLabel: string;
    autoClassifyHint: string;
    taxonomySummaryLabel: string;
    taxonomySummaryValue: string;
    participantsLabel: string;
    participantsOption: (n: number) => string;
    challengesLabel: string;
    challengesOption: (n: number) => string;
    dialogueTurnsLabel: string;
    dialogueTurnsOption: (n: number) => string;
    orchestratorTimeoutLabel: string;
    participantTimeoutLabel: string;
    modelModeLabel: string;
    modelModeAuto: string;
    modelModeManual: string;
    participantModelLabel: (label: string) => string;
    launchBtn: string;
    runningBtn: string;
    framingTitle: string;
    dialogueTurnLabel: (round: number, model: string) => string;
    turn1Label: string;
    waitingTurn1: string;
    turn2Label: string;
    thinkingLabel: string;
    followUpTitle: string;
    summaryTitle: string;
    tokensCallBadge: (tokens: number) => string;
    errMissingTopic: string;
    errSessionExpired: string;
    errMissingKeys: string;
    backToArena: string;
    docPageTitle: string;
    docPageSubtitle: string;
    docPurposeTitle: string;
    docPurposeBody: string;
    docModesTitle: string;
    docModesDebate: string;
    docModesDialogue: string;
    docControlsTitle: string;
    docControlsBody: string;
    docSecurityTitle: string;
    docSecurityBody: string;
    guidePageTitle: string;
    guidePageSubtitle: string;
    guideGeminiTitle: string;
    guideGeminiStep1Prefix: string;
    guideGeminiStep1Suffix: string;
    guideGeminiStep2: string;
    guideGeminiStep3Prefix: string;
    guideGeminiStep3Suffix: string;
    guideGeminiStep4: string;
    guideOpenRouterTitle: string;
    guideOpenRouterBadge: string;
    guideOpenRouterStep1Prefix: string;
    guideOpenRouterStep1Suffix: string;
    guideOpenRouterStep2: string;
    guideOpenRouterStep3Prefix: string;
    guideOpenRouterStep3Suffix: string;
    guideOpenRouterStep4: string;
    guideTipTitle: string;
    guideTipBody: string;
    profileTitle: string;
    profileSubtitle: string;
    guideShortLink: string;
    resetTokenCounterBtn: string;
    tokenBudgetLabel: string;
    apiKeysTitle: string;
    encryptionBadge: string;
    geminiKeyLabel: string;
    openrouterKeyLabel: string;
    saveProfileBtn: string;
    profileSavedMsg: string;
    resetPageTitle: string;
    resetPageSubtitle: string;
    resetInvalidSessionErr: string;
    newPasswordLabel: string;
    confirmPasswordLabel: string;
    updatePasswordBtn: string;
    passwordTooShortErr: string;
    passwordMismatchErr: string;
    passwordUpdatedMsg: string;
  }
> = {
  fr: {
    uiLangLabel: "Langue",
    loginSubtitle: "Connectez-vous pour lancer des débats multi-IA.",
    googleBtn: "Continuer avec Google",
    emailSectionTitle: "Ou avec adresse e-mail et mot de passe",
    emailPlaceholder: "Adresse e-mail",
    passwordPlaceholder: "Mot de passe (min. 6 caractères)",
    forgotPasswordBtn: "Mot de passe oublié ?",
    resetEmailTitle: "Réinitialiser le mot de passe",
    resetEmailSubtitle: "Saisissez votre adresse e-mail pour recevoir un lien sécurisé.",
    sendResetEmailBtn: "Envoyer le lien",
    cancelResetBtn: "Annuler",
    resetEmailMissingMsg: "Veuillez saisir une adresse e-mail.",
    resetEmailSentMsg: "Si un compte existe avec cet e-mail, un lien de réinitialisation a été envoyé.",
    loginBtn: "Se connecter",
    signupBtn: "Créer un compte",
    signupDoneMsg: "Inscription effectuée. Vérifiez votre boîte mail si la confirmation est activée.",
    connectedAs: "Connecté en tant que",
    tokensRemainingLabel: "Jetons restants",
    tokensUsedLabel: "utilisés",
    docLink: "Documentation",
    profileLink: "Profil & Clés API",
    logout: "Déconnexion",
    historyTitle: "Historique des débats",
    noHistory: "Aucun débat enregistré pour le moment.",
    modeDebate: "Débat",
    modeDialogue: "Duel",
    statusLabel: "Statut",
    clickToLoad: "cliquer pour charger",
    deleteDebateTitle: "Supprimer ce débat",
    newTopicTitle: "Nouveau sujet de débat",
    modeLabel: "Mode",
    topicPlaceholder: "Ex. : L'intelligence artificielle générale peut-elle posséder une conscience phénoménale ?",
    surpriseBtn: "Surprends-moi !",
    surpriseTopics: [
      "L'intelligence artificielle générale peut-elle posséder une conscience phénoménale ?",
      "Faut-il encadrer strictement la consommation énergétique des centres de calcul IA ?",
      "La démocratie représentative est-elle encore adaptée aux crises globales ?",
      "Le libre arbitre est-il compatible avec le déterminisme physique ?",
      "Les mathématiques sont-elles inventées par l'esprit humain ou découvertes ?",
    ],
    autoClassifyLabel: "Classification automatique par l'orchestrateur",
    autoClassifyHint: "Déterminée à partir de votre sujet au lancement",
    taxonomySummaryLabel: "Référentiel (5 domaines)",
    taxonomySummaryValue: "Philosophie & Éthique · Politique, Géopolitique & Société · Sciences exactes & Mathématiques · Technologie & Futur du travail · Culture, Histoire & Religions",
    participantsLabel: "Nombre de participants",
    participantsOption: (n) => `${n} IA participantes`,
    challengesLabel: "Nombre de relances de l'orchestrateur",
    challengesOption: (n) => (n === 0 ? "0 relance (1 tour)" : n === 1 ? "1 relance (2 tours)" : `${n} relances`),
    dialogueTurnsLabel: "Nombre de tours de parole (duel)",
    dialogueTurnsOption: (n) => `${n} tours (${n * 2} interventions)`,
    orchestratorTimeoutLabel: "Timeout orchestrateur",
    participantTimeoutLabel: "Timeout participants",
    modelModeLabel: "Sélection des modèles participants",
    modelModeAuto: "Automatique (modèles gratuits disponibles)",
    modelModeManual: "Choix manuel par participant",
    participantModelLabel: (label) => `Modèle ${label}`,
    launchBtn: "Lancer le débat",
    runningBtn: "Orchestration en cours...",
    framingTitle: "Cadrage posé par l'orchestrateur",
    dialogueTurnLabel: (round, model) => `Échange ${round} · ${model}`,
    turn1Label: "Tour 1 — Position initiale",
    waitingTurn1: "En attente du Tour 1...",
    turn2Label: "Tour 2 — Réponse à la relance",
    thinkingLabel: "Réflexion...",
    followUpTitle: "Relance critique de l'orchestrateur",
    summaryTitle: "Synthèse de l'orchestrateur",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} jetons`,
    errMissingTopic: "Veuillez saisir un sujet de débat.",
    errSessionExpired: "Session expirée, veuillez vous reconnecter.",
    errMissingKeys: "Clés API manquantes : configurez vos clés Gemini et OpenRouter dans Profil & Clés API.",
    backToArena: "Retour à l'arène",
    docPageTitle: "Documentation — Débat IA",
    docPageSubtitle: "Architecture multi-IA, modes d'échange, contrôle des temps d'exécution et sécurité.",
    docPurposeTitle: "1. Objectif de la plateforme",
    docPurposeBody: "Débat IA met en scène plusieurs modèles d'intelligence artificielle autour d'un thème structuré par un orchestrateur afin d'explorer les convergences, les tensions argumentatives et les limites de chaque perspective.",
    docModesTitle: "2. Modes disponibles",
    docModesDebate: "Mode Débat : un orchestrateur pose le cadrage, plusieurs IA défendent leurs positions sur un ou plusieurs tours, puis l'orchestrateur produit une relance critique et une synthèse structurée.",
    docModesDialogue: "Mode Duel : un échange direct et vif en plusieurs tours entre 2 IA sur un thème choisi ou généré aléatoirement.",
    docControlsTitle: "3. Réglages et timeouts",
    docControlsBody: "Vous pouvez ajuster le nombre de participants, le nombre de relances ou d'échanges, le mode de sélection des modèles ainsi que les délais maximum (timeouts) de l'orchestrateur et des participants.",
    docSecurityTitle: "4. Confidentialité et clés API",
    docSecurityBody: "Vos clés API Gemini et OpenRouter sont chiffrées avant stockage et utilisées uniquement pour exécuter vos requêtes de débat et suivre votre consommation de jetons.",
    guidePageTitle: "Guide d'obtention des clés API",
    guidePageSubtitle: "Obtenez gratuitement vos clés Google AI Studio (Gemini) et OpenRouter en quelques minutes.",
    guideGeminiTitle: "1. Clé API Google Gemini",
    guideGeminiStep1Prefix: "Rendez-vous sur ",
    guideGeminiStep1Suffix: " et connectez-vous avec votre compte Google.",
    guideGeminiStep2: "Acceptez les conditions d'utilisation si demandé.",
    guideGeminiStep3Prefix: "Cliquez sur « Get API key » puis sur « Create API key » dans ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Copiez la clé générée (commençant par AIza...) et collez-la dans Profil & Clés API.",
    guideOpenRouterTitle: "2. Clé API OpenRouter",
    guideOpenRouterBadge: "Modèles gratuits supportés",
    guideOpenRouterStep1Prefix: "Rendez-vous sur ",
    guideOpenRouterStep1Suffix: " et créez un compte ou connectez-vous.",
    guideOpenRouterStep2: "Ouvrez la section Keys / API Keys depuis le menu.",
    guideOpenRouterStep3Prefix: "Cliquez sur « Create Key » sur ",
    guideOpenRouterStep3Suffix: " et donnez-lui un nom.",
    guideOpenRouterStep4: "Copiez la clé (commençant par sk-or-...) et collez-la dans Profil & Clés API.",
    guideTipTitle: "Conseil pratique",
    guideTipBody: "En sélection automatique, l'application interroge les modèles gratuits disponibles sur OpenRouter et utilise Gemini pour l'orchestration avec repli automatique en cas de limite temporaire.",
    profileTitle: "Profil & Clés API",
    profileSubtitle: "Gérez votre budget de jetons et vos clés d'accès aux modèles.",
    guideShortLink: "Guide des clés API",
    resetTokenCounterBtn: "Réinitialiser le compteur",
    tokenBudgetLabel: "Budget total de jetons",
    apiKeysTitle: "Clés API (Gemini & OpenRouter)",
    encryptionBadge: "Chiffré au repos",
    geminiKeyLabel: "Clé API Google Gemini",
    openrouterKeyLabel: "Clé API OpenRouter",
    saveProfileBtn: "Enregistrer le profil",
    profileSavedMsg: "Profil et clés API enregistrés avec succès.",
    resetPageTitle: "Réinitialiser le mot de passe",
    resetPageSubtitle: "Définissez un nouveau mot de passe pour votre compte.",
    resetInvalidSessionErr: "Lien de réinitialisation invalide ou expiré. Demandez un nouveau lien depuis la page de connexion.",
    newPasswordLabel: "Nouveau mot de passe",
    confirmPasswordLabel: "Confirmer le mot de passe",
    updatePasswordBtn: "Mettre à jour le mot de passe",
    passwordTooShortErr: "Le mot de passe doit contenir au moins 6 caractères.",
    passwordMismatchErr: "Les deux mots de passe ne correspondent pas.",
    passwordUpdatedMsg: "Mot de passe mis à jour avec succès. Redirection vers l'arène...",
  },
  en: {
    uiLangLabel: "Language",
    loginSubtitle: "Sign in to launch multi-AI debates.",
    googleBtn: "Continue with Google",
    emailSectionTitle: "Or with email and password",
    emailPlaceholder: "Email address",
    passwordPlaceholder: "Password (min. 6 characters)",
    forgotPasswordBtn: "Forgot password?",
    resetEmailTitle: "Reset password",
    resetEmailSubtitle: "Enter your email address to receive a secure reset link.",
    sendResetEmailBtn: "Send link",
    cancelResetBtn: "Cancel",
    resetEmailMissingMsg: "Please enter an email address.",
    resetEmailSentMsg: "If an account exists with this email, a reset link has been sent.",
    loginBtn: "Sign in",
    signupBtn: "Sign up",
    signupDoneMsg: "Sign-up complete. Check your inbox if email confirmation is enabled.",
    connectedAs: "Signed in as",
    tokensRemainingLabel: "Remaining tokens",
    tokensUsedLabel: "used",
    docLink: "Documentation",
    profileLink: "Profile & API Keys",
    logout: "Sign out",
    historyTitle: "Debate history",
    noHistory: "No saved debates yet.",
    modeDebate: "Debate",
    modeDialogue: "Duel",
    statusLabel: "Status",
    clickToLoad: "click to load",
    deleteDebateTitle: "Delete this debate",
    newTopicTitle: "New debate topic",
    modeLabel: "Mode",
    topicPlaceholder: "E.g.: Can artificial general intelligence possess phenomenal consciousness?",
    surpriseBtn: "Surprise me!",
    surpriseTopics: [
      "Can artificial general intelligence possess phenomenal consciousness?",
      "Should energy consumption in AI data centers be strictly regulated?",
      "Is representative democracy still adapted to global crises?",
      "Is free will compatible with physical determinism?",
      "Are mathematics invented by the human mind or discovered?",
    ],
    autoClassifyLabel: "Automatic orchestrator classification",
    autoClassifyHint: "Determined from your topic at launch",
    taxonomySummaryLabel: "Taxonomy (5 domains)",
    taxonomySummaryValue: "Philosophy & Ethics · Politics, Geopolitics & Society · Exact Sciences & Mathematics · Technology & Future of Work · Culture, History & Religions",
    participantsLabel: "Number of participants",
    participantsOption: (n) => `${n} participating AIs`,
    challengesLabel: "Orchestrator follow-up rounds",
    challengesOption: (n) => (n === 0 ? "0 follow-up (1 round)" : n === 1 ? "1 follow-up (2 rounds)" : `${n} follow-ups`),
    dialogueTurnsLabel: "Speaking turns (duel)",
    dialogueTurnsOption: (n) => `${n} turns (${n * 2} replies)`,
    orchestratorTimeoutLabel: "Orchestrator timeout",
    participantTimeoutLabel: "Participant timeout",
    modelModeLabel: "Participant model selection",
    modelModeAuto: "Automatic (available free models)",
    modelModeManual: "Manual selection per participant",
    participantModelLabel: (label) => `Model ${label}`,
    launchBtn: "Launch debate",
    runningBtn: "Orchestrating...",
    framingTitle: "Orchestrator framing",
    dialogueTurnLabel: (round, model) => `Exchange ${round} · ${model}`,
    turn1Label: "Round 1 — Initial position",
    waitingTurn1: "Waiting for Round 1...",
    turn2Label: "Round 2 — Response to follow-up",
    thinkingLabel: "Thinking...",
    followUpTitle: "Orchestrator critical follow-up",
    summaryTitle: "Orchestrator synthesis",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} tokens`,
    errMissingTopic: "Please enter a debate topic.",
    errSessionExpired: "Session expired, please sign in again.",
    errMissingKeys: "Missing API keys: configure your Gemini and OpenRouter keys in Profile & API Keys.",
    backToArena: "Back to arena",
    docPageTitle: "Documentation — Débat IA",
    docPageSubtitle: "Multi-AI architecture, exchange modes, runtime controls, and security.",
    docPurposeTitle: "1. Platform Purpose",
    docPurposeBody: "Débat IA brings together multiple AI models around a topic structured by an orchestrator to explore convergences, argumentative tensions, and limits of each viewpoint.",
    docModesTitle: "2. Available Modes",
    docModesDebate: "Debate Mode: an orchestrator sets the framing, multiple AIs argue across one or more rounds, and the orchestrator delivers a critical follow-up and structured synthesis.",
    docModesDialogue: "Duel Mode: a fast-paced multi-turn exchange between 2 AIs on a chosen or randomly generated topic.",
    docControlsTitle: "3. Controls and Timeouts",
    docControlsBody: "You can adjust the number of participants, follow-up rounds or turns, model selection mode, and maximum timeouts for the orchestrator and participants.",
    docSecurityTitle: "4. Privacy and API Keys",
    docSecurityBody: "Your Gemini and OpenRouter API keys are encrypted at rest and used solely to execute your debate requests and track token usage.",
    guidePageTitle: "API Keys Guide",
    guidePageSubtitle: "Get your free Google AI Studio (Gemini) and OpenRouter API keys in a few minutes.",
    guideGeminiTitle: "1. Google Gemini API Key",
    guideGeminiStep1Prefix: "Go to ",
    guideGeminiStep1Suffix: " and sign in with your Google account.",
    guideGeminiStep2: "Accept the terms of service if prompted.",
    guideGeminiStep3Prefix: "Click « Get API key » then « Create API key » in ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Copy the generated key (starting with AIza...) and paste it into Profile & API Keys.",
    guideOpenRouterTitle: "2. OpenRouter API Key",
    guideOpenRouterBadge: "Free models supported",
    guideOpenRouterStep1Prefix: "Go to ",
    guideOpenRouterStep1Suffix: " and create an account or sign in.",
    guideOpenRouterStep2: "Open the Keys / API Keys section from the menu.",
    guideOpenRouterStep3Prefix: "Click « Create Key » on ",
    guideOpenRouterStep3Suffix: " and give it a name.",
    guideOpenRouterStep4: "Copy the key (starting with sk-or-...) and paste it into Profile & API Keys.",
    guideTipTitle: "Practical Tip",
    guideTipBody: "In automatic mode, the app queries available free OpenRouter models and uses Gemini for orchestration with automatic fallback on temporary limits.",
    profileTitle: "Profile & API Keys",
    profileSubtitle: "Manage your token budget and model access keys.",
    guideShortLink: "API keys guide",
    resetTokenCounterBtn: "Reset counter",
    tokenBudgetLabel: "Total token budget",
    apiKeysTitle: "API Keys (Gemini & OpenRouter)",
    encryptionBadge: "Encrypted at rest",
    geminiKeyLabel: "Google Gemini API Key",
    openrouterKeyLabel: "OpenRouter API Key",
    saveProfileBtn: "Save profile",
    profileSavedMsg: "Profile and API keys saved successfully.",
    resetPageTitle: "Reset password",
    resetPageSubtitle: "Set a new password for your account.",
    resetInvalidSessionErr: "Invalid or expired reset link. Request a new link from the sign-in page.",
    newPasswordLabel: "New password",
    confirmPasswordLabel: "Confirm password",
    updatePasswordBtn: "Update password",
    passwordTooShortErr: "Password must be at least 6 characters long.",
    passwordMismatchErr: "Passwords do not match.",
    passwordUpdatedMsg: "Password updated successfully. Redirecting to the arena...",
  },
  de: {
    uiLangLabel: "Sprache",
    loginSubtitle: "Melden Sie sich an, um Multi-KI-Debatten zu starten.",
    googleBtn: "Weiter mit Google",
    emailSectionTitle: "Oder mit E-Mail und Passwort",
    emailPlaceholder: "E-Mail-Adresse",
    passwordPlaceholder: "Passwort (mind. 6 Zeichen)",
    forgotPasswordBtn: "Passwort vergessen?",
    resetEmailTitle: "Passwort zurücksetzen",
    resetEmailSubtitle: "Geben Sie Ihre E-Mail-Adresse ein, um einen sicheren Link zu erhalten.",
    sendResetEmailBtn: "Link senden",
    cancelResetBtn: "Abbrechen",
    resetEmailMissingMsg: "Bitte geben Sie eine E-Mail-Adresse ein.",
    resetEmailSentMsg: "Falls ein Konto mit dieser E-Mail existiert, wurde ein Link zum Zurücksetzen gesendet.",
    loginBtn: "Anmelden",
    signupBtn: "Registrieren",
    signupDoneMsg: "Registrierung abgeschlossen. Prüfen Sie Ihr Postfach, falls eine Bestätigung nötig ist.",
    connectedAs: "Angemeldet als",
    tokensRemainingLabel: "Verbleibende Tokens",
    tokensUsedLabel: "verbraucht",
    docLink: "Dokumentation",
    profileLink: "Profil & API-Schlüssel",
    logout: "Abmelden",
    historyTitle: "Debattenverlauf",
    noHistory: "Noch keine gespeicherten Debatten.",
    modeDebate: "Debatte",
    modeDialogue: "Duell",
    statusLabel: "Status",
    clickToLoad: "zum Laden klicken",
    deleteDebateTitle: "Diese Debatte löschen",
    newTopicTitle: "Neues Debattenthema",
    modeLabel: "Modus",
    topicPlaceholder: "Z. B.: Kann künstliche allgemeine Intelligenz phänomenales Bewusstsein besitzen?",
    surpriseBtn: "Überrasch mich!",
    surpriseTopics: [
      "Kann künstliche allgemeine Intelligenz phänomenales Bewusstsein besitzen?",
      "Sollte der Energieverbrauch von KI-Rechenzentren streng reguliert werden?",
      "Ist die repräsentative Demokratie globalen Krisen noch gewachsen?",
      "Ist der freie Wille mit physikalischem Determinismus vereinbar?",
      "Wird Mathematik vom menschlichen Geist erfunden oder entdeckt?",
    ],
    autoClassifyLabel: "Automatische Klassifikation durch den Orchestrator",
    autoClassifyHint: "Wird beim Start aus Ihrem Thema ermittelt",
    taxonomySummaryLabel: "Taxonomie (5 Bereiche)",
    taxonomySummaryValue: "Philosophie & Ethik · Politik, Geopolitik & Gesellschaft · Exakte Wissenschaften & Mathematik · Technologie & Zukunft der Arbeit · Kultur, Geschichte & Religionen",
    participantsLabel: "Anzahl der Teilnehmer",
    participantsOption: (n) => `${n} teilnehmende KIs`,
    challengesLabel: "Nachfragen des Orchestrators",
    challengesOption: (n) => (n === 0 ? "0 Nachfragen (1 Runde)" : n === 1 ? "1 Nachfrage (2 Runden)" : `${n} Nachfragen`),
    dialogueTurnsLabel: "Rederunden (Duell)",
    dialogueTurnsOption: (n) => `${n} Runden (${n * 2} Beiträge)`,
    orchestratorTimeoutLabel: "Orchestrator-Timeout",
    participantTimeoutLabel: "Teilnehmer-Timeout",
    modelModeLabel: "Auswahl der Teilnehmermodelle",
    modelModeAuto: "Automatisch (verfügbare kostenlose Modelle)",
    modelModeManual: "Manuelle Auswahl pro Teilnehmer",
    participantModelLabel: (label) => `Modell ${label}`,
    launchBtn: "Debatte starten",
    runningBtn: "Orchestrierung läuft...",
    framingTitle: "Rahmung durch den Orchestrator",
    dialogueTurnLabel: (round, model) => `Austausch ${round} · ${model}`,
    turn1Label: "Runde 1 — Ausgangsposition",
    waitingTurn1: "Warte auf Runde 1...",
    turn2Label: "Runde 2 — Antwort auf Nachfrage",
    thinkingLabel: "Überlegt...",
    followUpTitle: "Kritische Nachfrage des Orchestrators",
    summaryTitle: "Synthese des Orchestrators",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} Tokens`,
    errMissingTopic: "Bitte geben Sie ein Debattenthema ein.",
    errSessionExpired: "Sitzung abgelaufen, bitte erneut anmelden.",
    errMissingKeys: "Fehlende API-Schlüssel: Konfigurieren Sie Gemini und OpenRouter unter Profil & API-Schlüssel.",
    backToArena: "Zurück zur Arena",
    docPageTitle: "Dokumentation — Débat IA",
    docPageSubtitle: "Multi-KI-Architektur, Austauschmodi, Laufzeitsteuerung und Sicherheit.",
    docPurposeTitle: "1. Ziel der Plattform",
    docPurposeBody: "Débat IA bringt mehrere KI-Modelle um ein vom Orchestrator strukturiertes Thema zusammen, um Gemeinsamkeiten, argumentative Spannungen und Grenzen jeder Perspektive auszuloten.",
    docModesTitle: "2. Verfügbare Modi",
    docModesDebate: "Debatten-Modus: Ein Orchestrator setzt den Rahmen, mehrere KIs argumentieren über eine oder mehrere Runden, und der Orchestrator liefert eine kritische Nachfrage sowie eine strukturierte Synthese.",
    docModesDialogue: "Duell-Modus: Ein direkter Austausch über mehrere Runden zwischen 2 KIs zu einem gewählten oder zufälligen Thema.",
    docControlsTitle: "3. Einstellungen und Timeouts",
    docControlsBody: "Sie können Teilnehmerzahl, Nachfragen oder Runden, Modellauswahl sowie maximale Timeouts für Orchestrator und Teilnehmer anpassen.",
    docSecurityTitle: "4. Datenschutz und API-Schlüssel",
    docSecurityBody: "Ihre Gemini- und OpenRouter-API-Schlüssel werden verschlüsselt gespeichert und ausschließlich für Ihre Debattenanfragen und Token-Zähler verwendet.",
    guidePageTitle: "Leitfaden für API-Schlüssel",
    guidePageSubtitle: "Erhalten Sie Ihre kostenlosen Google AI Studio (Gemini)- und OpenRouter-Schlüssel in wenigen Minuten.",
    guideGeminiTitle: "1. Google Gemini API-Schlüssel",
    guideGeminiStep1Prefix: "Gehen Sie zu ",
    guideGeminiStep1Suffix: " und melden Sie sich mit Ihrem Google-Konto an.",
    guideGeminiStep2: "Akzeptieren Sie bei Bedarf die Nutzungsbedingungen.",
    guideGeminiStep3Prefix: "Klicken Sie auf « Get API key » und dann auf « Create API key » in ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Kopieren Sie den Schlüssel (beginnend mit AIza...) und fügen Sie ihn unter Profil & API-Schlüssel ein.",
    guideOpenRouterTitle: "2. OpenRouter API-Schlüssel",
    guideOpenRouterBadge: "Kostenlose Modelle unterstützt",
    guideOpenRouterStep1Prefix: "Gehen Sie zu ",
    guideOpenRouterStep1Suffix: " und erstellen Sie ein Konto oder melden Sie sich an.",
    guideOpenRouterStep2: "Öffnen Sie im Menü den Bereich Keys / API Keys.",
    guideOpenRouterStep3Prefix: "Klicken Sie auf « Create Key » auf ",
    guideOpenRouterStep3Suffix: " und vergeben Sie einen Namen.",
    guideOpenRouterStep4: "Kopieren Sie den Schlüssel (beginnend mit sk-or-...) und fügen Sie ihn unter Profil & API-Schlüssel ein.",
    guideTipTitle: "Praktischer Tipp",
    guideTipBody: "Im automatischen Modus nutzt die App verfügbare kostenlose OpenRouter-Modelle und Gemini für die Orchestrierung mit automatischem Ausweichen bei temporären Limits.",
    profileTitle: "Profil & API-Schlüssel",
    profileSubtitle: "Verwalten Sie Ihr Token-Budget und Ihre Modell-Zugangsschlüssel.",
    guideShortLink: "API-Schlüssel-Leitfaden",
    resetTokenCounterBtn: "Zähler zurücksetzen",
    tokenBudgetLabel: "Gesamtes Token-Budget",
    apiKeysTitle: "API-Schlüssel (Gemini & OpenRouter)",
    encryptionBadge: "Verschlüsselt gespeichert",
    geminiKeyLabel: "Google Gemini API-Schlüssel",
    openrouterKeyLabel: "OpenRouter API-Schlüssel",
    saveProfileBtn: "Profil speichern",
    profileSavedMsg: "Profil und API-Schlüssel erfolgreich gespeichert.",
    resetPageTitle: "Passwort zurücksetzen",
    resetPageSubtitle: "Legen Sie ein neues Passwort für Ihr Konto fest.",
    resetInvalidSessionErr: "Ungültiger oder abgelaufener Link. Fordern Sie auf der Anmeldeseite einen neuen Link an.",
    newPasswordLabel: "Neues Passwort",
    confirmPasswordLabel: "Passwort bestätigen",
    updatePasswordBtn: "Passwort aktualisieren",
    passwordTooShortErr: "Das Passwort muss mindestens 6 Zeichen lang sein.",
    passwordMismatchErr: "Die beiden Passwörter stimmen nicht überein.",
    passwordUpdatedMsg: "Passwort erfolgreich aktualisiert. Weiterleitung zur Arena...",
  },
  es: {
    uiLangLabel: "Idioma",
    loginSubtitle: "Inicia sesión para lanzar debates multi-IA.",
    googleBtn: "Continuar con Google",
    emailSectionTitle: "O con correo electrónico y contraseña",
    emailPlaceholder: "Correo electrónico",
    passwordPlaceholder: "Contraseña (mín. 6 caracteres)",
    forgotPasswordBtn: "¿Olvidaste tu contraseña?",
    resetEmailTitle: "Restablecer contraseña",
    resetEmailSubtitle: "Introduce tu correo electrónico para recibir un enlace seguro.",
    sendResetEmailBtn: "Enviar enlace",
    cancelResetBtn: "Cancelar",
    resetEmailMissingMsg: "Por favor, introduce un correo electrónico.",
    resetEmailSentMsg: "Si existe una cuenta con este correo, se ha enviado un enlace de restablecimiento.",
    loginBtn: "Iniciar sesión",
    signupBtn: "Crear cuenta",
    signupDoneMsg: "Registro completado. Revisa tu correo si la confirmación está activa.",
    connectedAs: "Conectado como",
    tokensRemainingLabel: "Tokens restantes",
    tokensUsedLabel: "usados",
    docLink: "Documentación",
    profileLink: "Perfil y Claves API",
    logout: "Cerrar sesión",
    historyTitle: "Historial de debates",
    noHistory: "Aún no hay debates guardados.",
    modeDebate: "Debate",
    modeDialogue: "Duelo",
    statusLabel: "Estado",
    clickToLoad: "clic para cargar",
    deleteDebateTitle: "Eliminar este debate",
    newTopicTitle: "Nuevo tema de debate",
    modeLabel: "Modo",
    topicPlaceholder: "Ej.: ¿Puede la inteligencia artificial general poseer conciencia fenoménica?",
    surpriseBtn: "¡Sorpréndeme!",
    surpriseTopics: [
      "¿Puede la inteligencia artificial general poseer conciencia fenoménica?",
      "¿Debe regularse estrictamente el consumo energético de los centros de datos de IA?",
      "¿Sigue adaptada la democracia representativa a las crisis globales?",
      "¿Es compatible el libre albedrío con el determinismo físico?",
      "¿Las matemáticas se inventan en la mente humana o se descubren?",
    ],
    autoClassifyLabel: "Clasificación automática por el orquestador",
    autoClassifyHint: "Determinada a partir de tu tema al iniciar",
    taxonomySummaryLabel: "Taxonomía (5 dominios)",
    taxonomySummaryValue: "Filosofía y Ética · Política, Geopolítica y Sociedad · Ciencias exactas y Matemáticas · Tecnología y Futuro del trabajo · Cultura, Historia y Religiones",
    participantsLabel: "Número de participantes",
    participantsOption: (n) => `${n} IA participantes`,
    challengesLabel: "Repreguntas del orquestador",
    challengesOption: (n) => (n === 0 ? "0 repreguntas (1 ronda)" : n === 1 ? "1 repregunta (2 rondas)" : `${n} repreguntas`),
    dialogueTurnsLabel: "Turnos de palabra (duelo)",
    dialogueTurnsOption: (n) => `${n} turnos (${n * 2} intervenciones)`,
    orchestratorTimeoutLabel: "Timeout del orquestador",
    participantTimeoutLabel: "Timeout de participantes",
    modelModeLabel: "Selección de modelos participantes",
    modelModeAuto: "Automático (modelos gratuitos disponibles)",
    modelModeManual: "Selección manual por participante",
    participantModelLabel: (label) => `Modelo ${label}`,
    launchBtn: "Lanzar debate",
    runningBtn: "Orquestando...",
    framingTitle: "Planteamiento del orquestador",
    dialogueTurnLabel: (round, model) => `Intercambio ${round} · ${model}`,
    turn1Label: "Ronda 1 — Postura inicial",
    waitingTurn1: "Esperando Ronda 1...",
    turn2Label: "Ronda 2 — Respuesta a la repregunta",
    thinkingLabel: "Pensando...",
    followUpTitle: "Repregunta crítica del orquestador",
    summaryTitle: "Síntesis del orquestador",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} tokens`,
    errMissingTopic: "Por favor, introduce un tema de debate.",
    errSessionExpired: "Sesión caducada, vuelve a iniciar sesión.",
    errMissingKeys: "Faltan claves API: configura Gemini y OpenRouter en Perfil y Claves API.",
    backToArena: "Volver a la arena",
    docPageTitle: "Documentación — Débat IA",
    docPageSubtitle: "Arquitectura multi-IA, modos de intercambio, control de tiempos y seguridad.",
    docPurposeTitle: "1. Objetivo de la plataforma",
    docPurposeBody: "Débat IA reúne a varios modelos de IA en torno a un tema estructurado por un orquestador para explorar convergencias, tensiones argumentativas y límites de cada postura.",
    docModesTitle: "2. Modos disponibles",
    docModesDebate: "Modo Debate: un orquestador fija el planteamiento, varias IA argumentan en una o más rondas y el orquestador elabora una repregunta crítica y una síntesis estructurada.",
    docModesDialogue: "Modo Duelo: un intercambio ágil en varios turnos entre 2 IA sobre un tema elegido o generado aleatoriamente.",
    docControlsTitle: "3. Ajustes y timeouts",
    docControlsBody: "Puedes ajustar el número de participantes, repreguntas o turnos, el modo de selección de modelos y los tiempos máximos (timeouts) del orquestador y los participantes.",
    docSecurityTitle: "4. Privacidad y claves API",
    docSecurityBody: "Tus claves API de Gemini y OpenRouter se cifran en reposo y se usan únicamente para ejecutar tus consultas de debate y registrar el consumo de tokens.",
    guidePageTitle: "Guía para obtener claves API",
    guidePageSubtitle: "Obtén tus claves gratuitas de Google AI Studio (Gemini) y OpenRouter en pocos minutos.",
    guideGeminiTitle: "1. Clave API de Google Gemini",
    guideGeminiStep1Prefix: "Ve a ",
    guideGeminiStep1Suffix: " e inicia sesión con tu cuenta de Google.",
    guideGeminiStep2: "Acepta los términos de servicio si se solicita.",
    guideGeminiStep3Prefix: "Haz clic en « Get API key » y luego en « Create API key » en ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Copia la clave generada (empieza por AIza...) y pégala en Perfil y Claves API.",
    guideOpenRouterTitle: "2. Clave API de OpenRouter",
    guideOpenRouterBadge: "Modelos gratuitos compatibles",
    guideOpenRouterStep1Prefix: "Ve a ",
    guideOpenRouterStep1Suffix: " y crea una cuenta o inicia sesión.",
    guideOpenRouterStep2: "Abre la sección Keys / API Keys desde el menú.",
    guideOpenRouterStep3Prefix: "Haz clic en « Create Key » en ",
    guideOpenRouterStep3Suffix: " y asígnale un nombre.",
    guideOpenRouterStep4: "Copia la clave (empieza por sk-or-...) y pégala en Perfil y Claves API.",
    guideTipTitle: "Consejo práctico",
    guideTipBody: "En modo automático, la aplicación consulta los modelos gratuitos disponibles en OpenRouter y usa Gemini para la orquestación con respaldo automático ante límites temporales.",
    profileTitle: "Perfil y Claves API",
    profileSubtitle: "Gestiona tu presupuesto de tokens y tus claves de acceso a modelos.",
    guideShortLink: "Guía de claves API",
    resetTokenCounterBtn: "Reiniciar contador",
    tokenBudgetLabel: "Presupuesto total de tokens",
    apiKeysTitle: "Claves API (Gemini y OpenRouter)",
    encryptionBadge: "Cifrado en reposo",
    geminiKeyLabel: "Clave API de Google Gemini",
    openrouterKeyLabel: "Clave API de OpenRouter",
    saveProfileBtn: "Guardar perfil",
    profileSavedMsg: "Perfil y claves API guardados correctamente.",
    resetPageTitle: "Restablecer contraseña",
    resetPageSubtitle: "Define una nueva contraseña para tu cuenta.",
    resetInvalidSessionErr: "Enlace de restablecimiento no válido o caducado. Solicita uno nuevo desde la página de inicio de sesión.",
    newPasswordLabel: "Nueva contraseña",
    confirmPasswordLabel: "Confirmar contraseña",
    updatePasswordBtn: "Actualizar contraseña",
    passwordTooShortErr: "La contraseña debe tener al menos 6 caracteres.",
    passwordMismatchErr: "Ambas contraseñas no coinciden.",
    passwordUpdatedMsg: "Contraseña actualizada correctamente. Redirigiendo a la arena...",
  },
};
'@

Write-Utf8NoBom -RelPath "src\lib\i18n.ts" -Content $i18nCode

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}