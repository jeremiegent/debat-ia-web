export type UiLang = "fr" | "en" | "de" | "es";

export const UI_TEXT: Record<
  UiLang,
  {
    appTitle: string;
    connectedAs: string;
    logout: string;
    profileLink: string;
    docLink: string;
    guideLink: string;
    guideShortLink: string;
    profileTitle: string;
    profileSubtitle: string;
    encryptionBadge: string;
    tokenBudgetLabel: string;
    tokensUsedLabel: string;
    tokensRemainingLabel: string;
    tokensCallBadge: (n: number) => string;
    resetTokenCounterBtn: string;
    saveProfileBtn: string;
    profileSavedMsg: string;
    apiKeysTitle: string;
    geminiKeyLabel: string;
    openrouterKeyLabel: string;
    saveKeysBtn: string;
    keysSavedMsg: string;
    historyTitle: string;
    noHistory: string;
    clickToLoad: string;
    deleteDebateTitle: string;
    statusLabel: string;
    newTopicTitle: string;
    topicPlaceholder: string;
    modeLabel: string;
    modeDebate: string;
    modeDialogue: string;
    dialogueTurnsLabel: string;
    dialogueTurnsOption: (n: number) => string;
    participantsLabel: string;
    participantsOption: (n: number) => string;
    challengesLabel: string;
    challengesOption: (n: number) => string;
    uiLangLabel: string;
    orchestratorTimeoutLabel: string;
    participantTimeoutLabel: string;
    modelModeLabel: string;
    modelModeAuto: string;
    modelModeManual: string;
    participantModelLabel: (label: string) => string;
    launchBtn: string;
    runningBtn: string;
    framingTitle: string;
    turn1Label: string;
    turn2Label: string;
    dialogueTurnLabel: (round: number, speaker: string) => string;
    waitingTurn1: string;
    thinkingLabel: string;
    followUpTitle: string;
    summaryTitle: string;
    loginTitle: string;
    loginSubtitle: string;
    googleBtn: string;
    emailSectionTitle: string;
    emailPlaceholder: string;
    passwordPlaceholder: string;
    loginBtn: string;
    signupBtn: string;
    signupDoneMsg: string;
    forgotPasswordBtn: string;
    resetEmailTitle: string;
    resetEmailSubtitle: string;
    sendResetEmailBtn: string;
    cancelResetBtn: string;
    resetEmailSentMsg: string;
    resetEmailMissingMsg: string;
    resetPageTitle: string;
    resetPageSubtitle: string;
    newPasswordLabel: string;
    confirmPasswordLabel: string;
    updatePasswordBtn: string;
    passwordUpdatedMsg: string;
    passwordMismatchErr: string;
    passwordTooShortErr: string;
    resetInvalidSessionErr: string;
    errMissingTopic: string;
    errMissingKeys: string;
    errSessionExpired: string;
    guidePageTitle: string;
    guidePageSubtitle: string;
    backToArena: string;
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
  }
> = {
  fr: {
    appTitle: "AI Arena",
    connectedAs: "Connecté en tant que",
    logout: "Déconnexion",
    profileLink: "Profil",
    docLink: "Documentation",
    guideLink: "Guide clés API gratuites",
    guideShortLink: "Aide pas à pas",
    profileTitle: "Profil & Clés API",
    profileSubtitle:
      "Gérez vos clés API chiffrées et votre suivi de volume de tokens.",
    encryptionBadge: "Chiffrement AES-256-GCM dans Supabase",
    tokenBudgetLabel: "Volume de tokens alloué (suivi session)",
    tokensUsedLabel: "Tokens consommés",
    tokensRemainingLabel: "Tokens restants",
    tokensCallBadge: (n) => `${n} tokens`,
    resetTokenCounterBtn: "Réinitialiser le compteur",
    saveProfileBtn: "Enregistrer le profil",
    profileSavedMsg: "Paramètres enregistrés et clés chiffrées dans Supabase.",
    apiKeysTitle: "Mes clés API gratuites",
    geminiKeyLabel: "Clé Google AI Studio (Gemini)",
    openrouterKeyLabel: "Clé OpenRouter",
    saveKeysBtn: "Enregistrer les clés",
    keysSavedMsg: "Clés API chiffrées et enregistrées.",
    historyTitle: "Débats enregistrés",
    noHistory: "Aucun débat enregistré pour le moment.",
    clickToLoad: "Cliquer pour charger",
    deleteDebateTitle: "Supprimer ce débat",
    statusLabel: "Statut",
    newTopicTitle: "Nouvelle idée ou problématique",
    topicPlaceholder:
      "Ex. : Le libre arbitre est-il compatible avec le déterminisme biologique ?",
    modeLabel: "Mode d'échange :",
    modeDebate: "Débat multi-perspectives",
    modeDialogue: "Mode Dialogue (2 IA · répliques courtes)",
    dialogueTurnsLabel: "Tours d'échange (par IA) :",
    dialogueTurnsOption: (n) => `${n} tours (${n * 2} répliques · 2 phrases max)`,
    participantsLabel: "Participants :",
    participantsOption: (n) => `${n} modèles (parallèle)`,
    challengesLabel: "Relances orchestrateur :",
    challengesOption: (n) =>
      n === 0 ? "0 relance (synthèse directe)" : `${n} relance${n > 1 ? "s" : ""}`,
    uiLangLabel: "Langue interface :",
    orchestratorTimeoutLabel: "Timeout Orchestrateur",
    participantTimeoutLabel: "Timeout Participants",
    modelModeLabel: "Sélection modèles gratuits",
    modelModeAuto: "Automatique (disponibilité au moment de l'exécution)",
    modelModeManual: "Manuel (forcer le choix des modèles)",
    participantModelLabel: (label) => `${label} — modèle`,
    launchBtn: "Lancer",
    runningBtn: "Orchestration en cours...",
    framingTitle: "Cadrage posé par l'orchestrateur",
    turn1Label: "Tour 1",
    turn2Label: "Relance",
    dialogueTurnLabel: (round, speaker) => `Échange ${round} · ${speaker}`,
    waitingTurn1: "En attente de la contribution...",
    thinkingLabel: "Réflexion en cours...",
    followUpTitle: "Relance critique de l'orchestrateur",
    summaryTitle: "Synthèse de l'orchestrateur",
    loginTitle: "AI Arena",
    loginSubtitle:
      "Connecte-toi pour lancer et archiver des confrontations argumentées entre modèles.",
    googleBtn: "Continuer avec Google",
    emailSectionTitle: "Ou avec un compte e-mail gratuit :",
    emailPlaceholder: "adresse@exemple.com",
    passwordPlaceholder: "Mot de passe",
    loginBtn: "Connexion",
    signupBtn: "Créer un compte",
    signupDoneMsg: "Compte créé. Vérifie ta boîte mail si nécessaire.",
    forgotPasswordBtn: "Mot de passe oublié ?",
    resetEmailTitle: "Réinitialiser le mot de passe",
    resetEmailSubtitle:
      "Saisis l'adresse e-mail associée à ton compte pour recevoir un lien de réinitialisation.",
    sendResetEmailBtn: "Envoyer le lien",
    cancelResetBtn: "Retour à la connexion",
    resetEmailSentMsg:
      "Si un compte existe avec cette adresse, un e-mail de réinitialisation vient d'être envoyé.",
    resetEmailMissingMsg: "Saisis une adresse e-mail valide.",
    resetPageTitle: "Nouveau mot de passe",
    resetPageSubtitle:
      "Choisis un nouveau mot de passe pour ton compte AI Arena.",
    newPasswordLabel: "Nouveau mot de passe",
    confirmPasswordLabel: "Confirmer le nouveau mot de passe",
    updatePasswordBtn: "Mettre à jour le mot de passe",
    passwordUpdatedMsg:
      "Mot de passe mis à jour avec succès. Tu peux maintenant retourner à l'arène.",
    passwordMismatchErr: "Les deux mots de passe ne correspondent pas.",
    passwordTooShortErr: "Le mot de passe doit contenir au moins 6 caractères.",
    resetInvalidSessionErr:
      "Lien de réinitialisation invalide ou expiré. Demande un nouvel e-mail depuis la page de connexion.",
    errMissingTopic: "Saisis un sujet à faire débattre.",
    errMissingKeys:
      "Renseigne et enregistre tes clés Gemini et OpenRouter dans ton Profil (ou consulte l'aide).",
    errSessionExpired: "Session expirée, reconnecte-toi.",
    guidePageTitle: "Guide pas à pas : obtenir ses clés API gratuites",
    guidePageSubtitle:
      "Aucune carte bancaire requise pour démarrer avec le niveau gratuit.",
    backToArena: "← Retour à l'arène",
    guideGeminiTitle: "1. Clé API Gemini (Chef d'orchestre)",
    guideGeminiStep1Prefix: "Rends-toi sur",
    guideGeminiStep1Suffix: "et connecte-toi avec ton compte Google.",
    guideGeminiStep2:
      "Dans le menu latéral gauche, clique sur Get API key (Obtenir une clé API).",
    guideGeminiStep3Prefix:
      "Clique sur Create API key, sélectionne un projet (ou crée-en un nouveau), puis copie la clé générée (elle commence souvent par",
    guideGeminiStep3Suffix: ").",
    guideGeminiStep4:
      "Colle cette clé dans ton Profil puis clique sur Enregistrer.",
    guideOpenRouterTitle: "2. Clé API OpenRouter (Participants multiples)",
    guideOpenRouterBadge: "Modèles gratuits (:free)",
    guideOpenRouterStep1Prefix: "Rends-toi sur",
    guideOpenRouterStep1Suffix: "et crée un compte gratuit (avec Google ou e-mail).",
    guideOpenRouterStep2:
      "Ouvre la section Keys (Clés API) dans ton espace personnel.",
    guideOpenRouterStep3Prefix:
      "Clique sur Create Key, donne-lui un nom (ex.",
    guideOpenRouterStep3Suffix: ") et copie la clé (elle commence par sk-or-v1-...).",
    guideOpenRouterStep4:
      "Colle cette clé dans ton Profil puis clique sur Enregistrer.",
    guideTipTitle: "Conseil pratique",
    guideTipBody:
      "Les modèles gratuits peuvent parfois connaître des pics de charge ou des limites quotidiennes (429 free-models-per-day) : l'orchestrateur gère les timeouts et bascule automatiquement en cas de saturation.",
    docPageTitle: "Documentation — AI Arena",
    docPageSubtitle:
      "Architecture, modes d'orchestration, contrôle des paramètres et sécurité des clés API.",
    docPurposeTitle: "À quoi sert AI Arena ?",
    docPurposeBody:
      "AI Arena est un laboratoire d'exploration philosophique, scientifique et analytique. Plutôt que de se fier à une réponse unique, l'orchestrateur structure un sujet, fait intervenir plusieurs modèles de langage en parallèle, suscite des relances critiques et rédige une synthèse comparant convergences, tensions et limites argumentatives.",
    docModesTitle: "Modes d'échange disponibles",
    docModesDebate:
      "Débat multi-perspectives : de 2 à 5 modèles s'expriment en parallèle selon des angles d'analyse variés (empirique, conceptuel, historique/systémique, critique, prospectif). L'orchestrateur peut effectuer 0, 1 ou 2 relances avant la synthèse finale.",
    docModesDialogue:
      "Mode Dialogue : fait dialoguer 2 IA différentes sur un thème précis pendant 2 à 5 tours d'échange par modèle, avec des répliques limitées à 2 phrases courtes pour favoriser un échange vif et économe en tokens.",
    docControlsTitle: "Réglages, langue et résilience",
    docControlsBody:
      "L'interface est disponible en français, anglais, allemand et espagnol, tandis que les réponses des IA adoptent automatiquement la langue du sujet saisi. Vous pouvez ajuster les timeouts de l'orchestrateur et des participants, choisir entre détection automatique ou sélection manuelle des modèles gratuits, suivre votre consommation de tokens et gérer vos débats archivés.",
    docSecurityTitle: "Sécurité et chiffrement des clés API",
    docSecurityBody:
      "Vos clés API sont chiffrées côté serveur avec l'algorithme AES-256-GCM (vecteur d'initialisation aléatoire et étiquette d'authentification) avant d'être stockées dans la table user_api_keys de Supabase, protégée par Row Level Security (RLS).",
  },
  en: {
    appTitle: "AI Arena",
    connectedAs: "Signed in as",
    logout: "Sign out",
    profileLink: "Profile",
    docLink: "Documentation",
    guideLink: "Free API keys guide",
    guideShortLink: "Step-by-step help",
    profileTitle: "Profile & API Keys",
    profileSubtitle:
      "Manage your encrypted API keys and track your token volume.",
    encryptionBadge: "AES-256-GCM encryption in Supabase",
    tokenBudgetLabel: "Allocated token volume (session tracking)",
    tokensUsedLabel: "Tokens used",
    tokensRemainingLabel: "Tokens remaining",
    tokensCallBadge: (n) => `${n} tokens`,
    resetTokenCounterBtn: "Reset counter",
    saveProfileBtn: "Save profile",
    profileSavedMsg: "Settings saved and keys encrypted in Supabase.",
    apiKeysTitle: "My free API keys",
    geminiKeyLabel: "Google AI Studio Key (Gemini)",
    openrouterKeyLabel: "OpenRouter Key",
    saveKeysBtn: "Save keys",
    keysSavedMsg: "API keys encrypted and saved.",
    historyTitle: "Saved debates",
    noHistory: "No saved debates yet.",
    clickToLoad: "Click to load",
    deleteDebateTitle: "Delete this debate",
    statusLabel: "Status",
    newTopicTitle: "New idea or problem statement",
    topicPlaceholder:
      "E.g.: Is free will compatible with biological determinism?",
    modeLabel: "Interaction mode:",
    modeDebate: "Multi-perspective debate",
    modeDialogue: "Dialogue mode (2 AIs · short replies)",
    dialogueTurnsLabel: "Exchange turns (per AI):",
    dialogueTurnsOption: (n) => `${n} turns (${n * 2} replies · max 2 sentences)`,
    participantsLabel: "Participants:",
    participantsOption: (n) => `${n} models (parallel)`,
    challengesLabel: "Orchestrator challenges:",
    challengesOption: (n) =>
      n === 0 ? "0 challenges (direct synthesis)" : `${n} challenge${n > 1 ? "s" : ""}`,
    uiLangLabel: "Interface language:",
    orchestratorTimeoutLabel: "Orchestrator Timeout",
    participantTimeoutLabel: "Participants Timeout",
    modelModeLabel: "Free models selection",
    modelModeAuto: "Automatic (detect available models at runtime)",
    modelModeManual: "Manual (force specific models)",
    participantModelLabel: (label) => `${label} — model`,
    launchBtn: "Launch",
    runningBtn: "Orchestrating...",
    framingTitle: "Problem framing by orchestrator",
    turn1Label: "Round 1",
    turn2Label: "Challenge response",
    dialogueTurnLabel: (round, speaker) => `Turn ${round} · ${speaker}`,
    waitingTurn1: "Waiting for contribution...",
    thinkingLabel: "Thinking...",
    followUpTitle: "Critical challenge by orchestrator",
    summaryTitle: "Orchestrator synthesis",
    loginTitle: "AI Arena",
    loginSubtitle:
      "Sign in to launch and archive structured debates across multiple models.",
    googleBtn: "Continue with Google",
    emailSectionTitle: "Or with a free email account:",
    emailPlaceholder: "name@example.com",
    passwordPlaceholder: "Password",
    loginBtn: "Sign in",
    signupBtn: "Create account",
    signupDoneMsg: "Account created. Check your inbox if confirmation is required.",
    forgotPasswordBtn: "Forgot password?",
    resetEmailTitle: "Reset password",
    resetEmailSubtitle:
      "Enter the email address linked to your account to receive a password reset link.",
    sendResetEmailBtn: "Send reset link",
    cancelResetBtn: "Back to sign in",
    resetEmailSentMsg:
      "If an account exists for that email, a password reset link has been sent.",
    resetEmailMissingMsg: "Enter a valid email address.",
    resetPageTitle: "New password",
    resetPageSubtitle: "Choose a new password for your AI Arena account.",
    newPasswordLabel: "New password",
    confirmPasswordLabel: "Confirm new password",
    updatePasswordBtn: "Update password",
    passwordUpdatedMsg:
      "Password updated successfully. You can now return to the arena.",
    passwordMismatchErr: "Passwords do not match.",
    passwordTooShortErr: "Password must be at least 6 characters long.",
    resetInvalidSessionErr:
      "Invalid or expired reset link. Request a new email from the sign-in page.",
    errMissingTopic: "Enter a topic to debate.",
    errMissingKeys:
      "Enter and save your Gemini and OpenRouter keys in your Profile (or check the help guide).",
    errSessionExpired: "Session expired, please sign in again.",
    guidePageTitle: "Step-by-step guide: get your free API keys",
    guidePageSubtitle:
      "No credit card required to get started on the free tier.",
    backToArena: "← Back to arena",
    guideGeminiTitle: "1. Gemini API Key (Orchestrator)",
    guideGeminiStep1Prefix: "Go to",
    guideGeminiStep1Suffix: "and sign in with your Google account.",
    guideGeminiStep2:
      "In the left sidebar, click Get API key.",
    guideGeminiStep3Prefix:
      "Click Create API key, select or create a project, and copy the generated key (it often starts with",
    guideGeminiStep3Suffix: ").",
    guideGeminiStep4:
      "Paste this key in your Profile and click Save.",
    guideOpenRouterTitle: "2. OpenRouter API Key (Multiple participants)",
    guideOpenRouterBadge: "Free models (:free)",
    guideOpenRouterStep1Prefix: "Go to",
    guideOpenRouterStep1Suffix: "and create a free account (with Google or email).",
    guideOpenRouterStep2:
      "Open the Keys section in your account dashboard.",
    guideOpenRouterStep3Prefix:
      "Click Create Key, give it a name (e.g.",
    guideOpenRouterStep3Suffix: ") and copy the key (it starts with sk-or-v1-...).",
    guideOpenRouterStep4:
      "Paste this key in your Profile and click Save.",
    guideTipTitle: "Practical tip",
    guideTipBody:
      "Free models can experience traffic spikes or daily limits (429 free-models-per-day): the orchestrator handles timeouts and switches engines automatically when needed.",
    docPageTitle: "Documentation — AI Arena",
    docPageSubtitle:
      "Architecture, orchestration modes, runtime controls, and API key security.",
    docPurposeTitle: "What is AI Arena for?",
    docPurposeBody:
      "AI Arena is a laboratory for philosophical, scientific, and analytical exploration. Instead of relying on a single output, the orchestrator frames a topic, queries multiple models in parallel, raises critical challenges, and produces a synthesis mapping agreements, tensions, and argumentative boundaries.",
    docModesTitle: "Available interaction modes",
    docModesDebate:
      "Multi-perspective debate: 2 to 5 models respond in parallel across distinct analytical lenses (empirical, conceptual, historical/systemic, critical, forward-looking). The orchestrator can run 0, 1, or 2 challenge rounds before synthesis.",
    docModesDialogue:
      "Dialogue mode: pairs 2 distinct AIs on a theme for 2 to 5 exchange turns per model, capped at 2 short sentences per reply for concise, token-efficient conversation.",
    docControlsTitle: "Language, timeouts, and resilience",
    docControlsBody:
      "The interface supports French, English, German, and Spanish, while model outputs automatically match the language of your submitted topic. You can configure orchestrator and participant timeouts, toggle automatic or manual free-model selection, track token usage, and reload or delete saved debates.",
    docSecurityTitle: "API key security and encryption",
    docSecurityBody:
      "Your API keys are encrypted server-side using AES-256-GCM (random initialization vector and authentication tag) before being stored in Supabase's user_api_keys table protected by Row Level Security (RLS).",
  },
  de: {
    appTitle: "AI Arena",
    connectedAs: "Angemeldet als",
    logout: "Abmelden",
    profileLink: "Profil",
    docLink: "Dokumentation",
    guideLink: "Anleitung kostenlose API-Keys",
    guideShortLink: "Schritt-für-Schritt-Hilfe",
    profileTitle: "Profil & API-Keys",
    profileSubtitle:
      "Verwalte deine verschlüsselten API-Keys und verfolge dein Token-Volumen.",
    encryptionBadge: "AES-256-GCM-Verschlüsselung in Supabase",
    tokenBudgetLabel: "Zugewiesenes Token-Volumen (Session-Tracking)",
    tokensUsedLabel: "Verbrauchte Tokens",
    tokensRemainingLabel: "Verbleibende Tokens",
    tokensCallBadge: (n) => `${n} Tokens`,
    resetTokenCounterBtn: "Zähler zurücksetzen",
    saveProfileBtn: "Profil speichern",
    profileSavedMsg: "Einstellungen gespeichert und Keys in Supabase verschlüsselt.",
    apiKeysTitle: "Meine kostenlosen API-Keys",
    geminiKeyLabel: "Google AI Studio Key (Gemini)",
    openrouterKeyLabel: "OpenRouter Key",
    saveKeysBtn: "Keys speichern",
    keysSavedMsg: "API-Keys verschlüsselt und gespeichert.",
    historyTitle: "Gespeicherte Debatten",
    noHistory: "Noch keine gespeicherten Debatten.",
    clickToLoad: "Zum Laden klicken",
    deleteDebateTitle: "Diese Debatte löschen",
    statusLabel: "Status",
    newTopicTitle: "Neue Idee oder Fragestellung",
    topicPlaceholder:
      "Z. B.: Ist der freie Wille mit biologischem Determinismus vereinbar?",
    modeLabel: "Interaktionsmodus:",
    modeDebate: "Multi-Perspektiven-Debatte",
    modeDialogue: "Dialogmodus (2 KIs · kurze Antworten)",
    dialogueTurnsLabel: "Austauschrunden (pro KI):",
    dialogueTurnsOption: (n) => `${n} Runden (${n * 2} Beiträge · max. 2 Sätze)`,
    participantsLabel: "Teilnehmer:",
    participantsOption: (n) => `${n} Modelle (parallel)`,
    challengesLabel: "Orchestrator-Rückfragen:",
    challengesOption: (n) =>
      n === 0 ? "0 Rückfragen (direkte Synthese)" : `${n} Rückfrage${n > 1 ? "n" : ""}`,
    uiLangLabel: "Oberflächensprache:",
    orchestratorTimeoutLabel: "Orchestrator-Timeout",
    participantTimeoutLabel: "Teilnehmer-Timeout",
    modelModeLabel: "Auswahl freier Modelle",
    modelModeAuto: "Automatisch (Verfügbarkeit zur Laufzeit prüfen)",
    modelModeManual: "Manuell (Modelle fest vorgeben)",
    participantModelLabel: (label) => `${label} — Modell`,
    launchBtn: "Starten",
    runningBtn: "Orchestrierung läuft...",
    framingTitle: "Rahmung durch den Orchestrator",
    turn1Label: "Runde 1",
    turn2Label: "Antwort auf Rückfrage",
    dialogueTurnLabel: (round, speaker) => `Runde ${round} · ${speaker}`,
    waitingTurn1: "Wartet auf Beitrag...",
    thinkingLabel: "Denkt nach...",
    followUpTitle: "Kritische Rückfrage des Orchestrators",
    summaryTitle: "Synthese des Orchestrators",
    loginTitle: "AI Arena",
    loginSubtitle:
      "Melde dich an, um argumentierte Debatten zwischen Modellen zu starten und zu speichern.",
    googleBtn: "Mit Google fortfahren",
    emailSectionTitle: "Oder mit einem kostenlosen E-Mail-Konto:",
    emailPlaceholder: "name@beispiel.de",
    passwordPlaceholder: "Passwort",
    loginBtn: "Anmelden",
    signupBtn: "Konto erstellen",
    signupDoneMsg: "Konto erstellt. Prüfe ggf. dein Postfach zur Bestätigung.",
    forgotPasswordBtn: "Passwort vergessen?",
    resetEmailTitle: "Passwort zurücksetzen",
    resetEmailSubtitle:
      "Gib die E-Mail-Adresse deines Kontos ein, um einen Link zum Zurücksetzen zu erhalten.",
    sendResetEmailBtn: "Link senden",
    cancelResetBtn: "Zurück zur Anmeldung",
    resetEmailSentMsg:
      "Falls ein Konto mit dieser E-Mail existiert, wurde ein Link zum Zurücksetzen gesendet.",
    resetEmailMissingMsg: "Bitte eine gültige E-Mail-Adresse eingeben.",
    resetPageTitle: "Neues Passwort",
    resetPageSubtitle: "Wähle ein neues Passwort für dein AI-Arena-Konto.",
    newPasswordLabel: "Neues Passwort",
    confirmPasswordLabel: "Neues Passwort bestätigen",
    updatePasswordBtn: "Passwort aktualisieren",
    passwordUpdatedMsg:
      "Passwort erfolgreich aktualisiert. Du kannst jetzt zur Arena zurückkehren.",
    passwordMismatchErr: "Die Passwörter stimmen nicht überein.",
    passwordTooShortErr: "Das Passwort muss mindestens 6 Zeichen lang sein.",
    resetInvalidSessionErr:
      "Ungültiger oder abgelaufener Link. Fordere auf der Anmeldeseite einen neuen Link an.",
    errMissingTopic: "Gib ein Debattenthema ein.",
    errMissingKeys:
      "Gib zuerst deine Gemini- und OpenRouter-Keys in deinem Profil ein (siehe Hilfe).",
    errSessionExpired: "Sitzung abgelaufen, bitte neu anmelden.",
    guidePageTitle: "Schritt-für-Schritt-Anleitung: kostenlose API-Keys erhalten",
    guidePageSubtitle:
      "Für den kostenlosen Einstieg ist keine Kreditkarte erforderlich.",
    backToArena: "← Zurück zur Arena",
    guideGeminiTitle: "1. Gemini API-Key (Orchestrator)",
    guideGeminiStep1Prefix: "Gehe auf",
    guideGeminiStep1Suffix: "und melde dich mit deinem Google-Konto an.",
    guideGeminiStep2:
      "Klicke in der linken Seitenleiste auf Get API key.",
    guideGeminiStep3Prefix:
      "Klicke auf Create API key, wähle ein Projekt aus (oder erstelle eines) und kopiere den Key (beginnt oft mit",
    guideGeminiStep3Suffix: ").",
    guideGeminiStep4:
      "Füge den Key in deinem Profil ein und klicke auf Speichern.",
    guideOpenRouterTitle: "2. OpenRouter API-Key (Mehrere Teilnehmer)",
    guideOpenRouterBadge: "Kostenlose Modelle (:free)",
    guideOpenRouterStep1Prefix: "Gehe auf",
    guideOpenRouterStep1Suffix: "und erstelle ein kostenloses Konto (mit Google oder E-Mail).",
    guideOpenRouterStep2:
      "Öffne in deinem Konto den Bereich Keys.",
    guideOpenRouterStep3Prefix:
      "Klicke auf Create Key, vergib einen Namen (z. B.",
    guideOpenRouterStep3Suffix: ") und kopiere den Key (beginnt mit sk-or-v1-...).",
    guideOpenRouterStep4:
      "Füge den Key in deinem Profil ein und klicke auf Speichern.",
    guideTipTitle: "Praxistipp",
    guideTipBody:
      "Kostenlose Modelle können Lastspitzen oder Tageslimits (429 free-models-per-day) erreichen: Der Orchestrator verarbeitet Timeouts und wechselt bei Bedarf automatisch den Engine-Pfad.",
    docPageTitle: "Dokumentation — AI Arena",
    docPageSubtitle:
      "Architektur, Orchestrierungsmodi, Parameter und Sicherheit der API-Keys.",
    docPurposeTitle: "Wozu dient AI Arena?",
    docPurposeBody:
      "AI Arena ist eine Plattform für philosophische, wissenschaftliche und analytische Untersuchungen. Statt einer Einzelantwort strukturiert der Orchestrator das Thema, lässt mehrere Modelle parallel argumentieren, stellt kritische Rückfragen und erstellt eine Synthese über Übereinstimmungen, Spannungen und Grenzen.",
    docModesTitle: "Verfügbare Interaktionsmodi",
    docModesDebate:
      "Multi-Perspektiven-Debatte: 2 bis 5 Modelle antworten parallel aus unterschiedlichen Blickwinkeln (empirisch, konzeptionell, historisch/systemisch, kritisch, zukunftsorientiert). Der Orchestrator kann 0, 1 oder 2 Rückfragerunden durchführen.",
    docModesDialogue:
      "Dialogmodus: lässt 2 unterschiedliche KIs über 2 bis 5 Austauschrunden pro Modell miteinander sprechen, begrenzt auf maximal 2 kurze Sätze pro Beitrag für kompakte und tokensparende Dialoge.",
    docControlsTitle: "Sprache, Timeouts und Ausfallsicherheit",
    docControlsBody:
      "Die Benutzeroberfläche unterstützt Französisch, Englisch, Deutsch und Spanisch, während KI-Antworten automatisch der Sprache des eingegebenen Themas folgen. Timeouts für Orchestrator und Teilnehmer, automatische oder manuelle Modellauswahl, Token-Tracking sowie Laden und Löschen gespeicherter Debatten sind direkt integriert.",
    docSecurityTitle: "Sicherheit und Verschlüsselung der API-Keys",
    docSecurityBody:
      "API-Keys werden serverseitig mit AES-256-GCM (zufälliger Initialisierungsvektor und Authentifizierungs-Tag) verschlüsselt und in der durch Row Level Security (RLS) geschützten Supabase-Tabelle user_api_keys gespeichert.",
  },
  es: {
    appTitle: "AI Arena",
    connectedAs: "Conectado como",
    logout: "Cerrar sesión",
    profileLink: "Perfil",
    docLink: "Documentación",
    guideLink: "Guía claves API gratuitas",
    guideShortLink: "Ayuda paso a paso",
    profileTitle: "Perfil y Claves API",
    profileSubtitle:
      "Gestiona tus claves API cifradas y sigue tu volumen de tokens.",
    encryptionBadge: "Cifrado AES-256-GCM en Supabase",
    tokenBudgetLabel: "Volumen de tokens asignado (seguimiento de sesión)",
    tokensUsedLabel: "Tokens consumidos",
    tokensRemainingLabel: "Tokens restantes",
    tokensCallBadge: (n) => `${n} tokens`,
    resetTokenCounterBtn: "Reiniciar contador",
    saveProfileBtn: "Guardar perfil",
    profileSavedMsg: "Ajustes guardados y claves cifradas en Supabase.",
    apiKeysTitle: "Mis claves API gratuitas",
    geminiKeyLabel: "Clave Google AI Studio (Gemini)",
    openrouterKeyLabel: "Clave OpenRouter",
    saveKeysBtn: "Guardar claves",
    keysSavedMsg: "Claves API cifradas y guardadas.",
    historyTitle: "Debates guardados",
    noHistory: "Aún no hay debates guardados.",
    clickToLoad: "Clic para cargar",
    deleteDebateTitle: "Eliminar este debate",
    statusLabel: "Estado",
    newTopicTitle: "Nueva idea o problemática",
    topicPlaceholder:
      "Ej.: ¿Es compatible el libre albedrío con el determinismo biológico?",
    modeLabel: "Modo de interacción:",
    modeDebate: "Debate multiperspectiva",
    modeDialogue: "Modo Diálogo (2 IAs · réplicas breves)",
    dialogueTurnsLabel: "Turnos de intercambio (por IA):",
    dialogueTurnsOption: (n) => `${n} turnos (${n * 2} réplicas · máx. 2 frases)`,
    participantsLabel: "Participantes:",
    participantsOption: (n) => `${n} modelos (paralelo)`,
    challengesLabel: "Réplicas del orquestador:",
    challengesOption: (n) =>
      n === 0 ? "0 réplicas (síntesis directa)" : `${n} réplica${n > 1 ? "s" : ""}`,
    uiLangLabel: "Idioma interfaz:",
    orchestratorTimeoutLabel: "Timeout Orquestador",
    participantTimeoutLabel: "Timeout Participantes",
    modelModeLabel: "Selección modelos gratuitos",
    modelModeAuto: "Automático (detectar disponibilidad al ejecutar)",
    modelModeManual: "Manual (forzar elección de modelos)",
    participantModelLabel: (label) => `${label} — modelo`,
    launchBtn: "Iniciar",
    runningBtn: "Orquestando...",
    framingTitle: "Encuadre planteado por el orquestador",
    turn1Label: "Ronda 1",
    turn2Label: "Respuesta a la réplica",
    dialogueTurnLabel: (round, speaker) => `Turno ${round} · ${speaker}`,
    waitingTurn1: "Esperando contribución...",
    thinkingLabel: "Pensando...",
    followUpTitle: "Réplica crítica del orquestador",
    summaryTitle: "Síntesis del orquestador",
    loginTitle: "AI Arena",
    loginSubtitle:
      "Inicia sesión para lanzar y archivar debates estructurados entre modelos.",
    googleBtn: "Continuar con Google",
    emailSectionTitle: "O con una cuenta de correo gratuita:",
    emailPlaceholder: "nombre@ejemplo.com",
    passwordPlaceholder: "Contraseña",
    loginBtn: "Iniciar sesión",
    signupBtn: "Crear cuenta",
    signupDoneMsg: "Cuenta creada. Revisa tu correo si se requiere confirmación.",
    forgotPasswordBtn: "¿Olvidaste tu contraseña?",
    resetEmailTitle: "Restablecer contraseña",
    resetEmailSubtitle:
      "Introduce el correo asociado a tu cuenta para recibir un enlace de restablecimiento.",
    sendResetEmailBtn: "Enviar enlace",
    cancelResetBtn: "Volver a iniciar sesión",
    resetEmailSentMsg:
      "Si existe una cuenta con ese correo, se ha enviado un enlace de restablecimiento.",
    resetEmailMissingMsg: "Introduce una dirección de correo válida.",
    resetPageTitle: "Nueva contraseña",
    resetPageSubtitle: "Elige una nueva contraseña para tu cuenta de AI Arena.",
    newPasswordLabel: "Nueva contraseña",
    confirmPasswordLabel: "Confirmar nueva contraseña",
    updatePasswordBtn: "Actualizar contraseña",
    passwordUpdatedMsg:
      "Contraseña actualizada correctamente. Ya puedes volver a la arena.",
    passwordMismatchErr: "Las contraseñas no coinciden.",
    passwordTooShortErr: "La contraseña debe tener al menos 6 caracteres.",
    resetInvalidSessionErr:
      "Enlace de restablecimiento no válido o caducado. Solicita uno nuevo desde el inicio de sesión.",
    errMissingTopic: "Escribe un tema para debatir.",
    errMissingKeys:
      "Introduce y guarda primero tus claves de Gemini y OpenRouter en tu Perfil (o consulta la ayuda).",
    errSessionExpired: "Sesión caducada, vuelve a iniciar sesión.",
    guidePageTitle: "Guía paso a paso: obtener tus claves API gratuitas",
    guidePageSubtitle:
      "No se requiere tarjeta bancaria para empezar en el nivel gratuito.",
    backToArena: "← Volver a la arena",
    guideGeminiTitle: "1. Clave API Gemini (Orquestador)",
    guideGeminiStep1Prefix: "Ve a",
    guideGeminiStep1Suffix: "e inicia sesión con tu cuenta de Google.",
    guideGeminiStep2:
      "En el menú lateral izquierdo, haz clic en Get API key.",
    guideGeminiStep3Prefix:
      "Haz clic en Create API key, selecciona o crea un proyecto y copia la clave generada (suele empezar por",
    guideGeminiStep3Suffix: ").",
    guideGeminiStep4:
      "Pega esta clave en tu Perfil y haz clic en Guardar.",
    guideOpenRouterTitle: "2. Clave API OpenRouter (Múltiples participantes)",
    guideOpenRouterBadge: "Modelos gratuitos (:free)",
    guideOpenRouterStep1Prefix: "Ve a",
    guideOpenRouterStep1Suffix: "y crea una cuenta gratuita (con Google o correo).",
    guideOpenRouterStep2:
      "Abre la sección Keys en tu panel de usuario.",
    guideOpenRouterStep3Prefix:
      "Haz clic en Create Key, asígnale un nombre (ej.",
    guideOpenRouterStep3Suffix: ") y copia la clave (empieza por sk-or-v1-...).",
    guideOpenRouterStep4:
      "Pega esta clave en tu Perfil y haz clic en Guardar.",
    guideTipTitle: "Consejo práctico",
    guideTipBody:
      "Los modelos gratuitos pueden sufrir picos de carga o límites diarios (429 free-models-per-day): el orquestador gestiona los timeouts y cambia automáticamente de motor cuando es necesario.",
    docPageTitle: "Documentación — AI Arena",
    docPageSubtitle:
      "Arquitectura, modos de orquestación, controles y seguridad de las claves API.",
    docPurposeTitle: "¿Para qué sirve AI Arena?",
    docPurposeBody:
      "AI Arena es un laboratorio de exploración filosófica, científica y analítica. En lugar de depender de una sola respuesta, el orquestador encuadra un tema, consulta varios modelos en paralelo, plantea réplicas críticas y redacta una síntesis sobre acuerdos, tensiones y límites argumentativos.",
    docModesTitle: "Modos de interacción disponibles",
    docModesDebate:
      "Debate multiperspectiva: entre 2 y 5 modelos responden en paralelo desde distintos enfoques (empírico, conceptual, histórico/sistémico, crítico, prospectivo). El orquestador puede ejecutar 0, 1 o 2 réplicas antes de la síntesis.",
    docModesDialogue:
      "Modo Diálogo: enfrenta o hace dialogar a 2 IA distintas sobre un tema durante 2 a 5 turnos por modelo, limitando cada réplica a 2 frases breves para lograr un intercambio ágil y con bajo consumo de tokens.",
    docControlsTitle: "Idioma, timeouts y resiliencia",
    docControlsBody:
      "La interfaz está disponible en francés, inglés, alemán y español, mientras que las respuestas de las IA adoptan automáticamente el idioma del tema introducido. Puedes ajustar los timeouts del orquestador y los participantes, elegir entre selección automática o manual de modelos gratuitos, controlar el consumo de tokens y cargar o eliminar debates guardados.",
    docSecurityTitle: "Seguridad y cifrado de claves API",
    docSecurityBody:
      "Tus claves API se cifran en el servidor mediante AES-256-GCM (vector de inicialización aleatorio y etiqueta de autenticación) antes de guardarse en la tabla user_api_keys de Supabase protegida por Row Level Security (RLS).",
  },
};