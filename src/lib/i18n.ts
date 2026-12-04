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
    loginSubtitle: "Connectez-vous pour lancer des dÃ©bats multi-IA.",
    googleBtn: "Continuer avec Google",
    emailSectionTitle: "Ou avec adresse e-mail et mot de passe",
    emailPlaceholder: "Adresse e-mail",
    passwordPlaceholder: "Mot de passe (min. 6 caractÃ¨res)",
    forgotPasswordBtn: "Mot de passe oubliÃ© ?",
    resetEmailTitle: "RÃ©initialiser le mot de passe",
    resetEmailSubtitle: "Saisissez votre adresse e-mail pour recevoir un lien sÃ©curisÃ©.",
    sendResetEmailBtn: "Envoyer le lien",
    cancelResetBtn: "Annuler",
    resetEmailMissingMsg: "Veuillez saisir une adresse e-mail.",
    resetEmailSentMsg: "Si un compte existe avec cet e-mail, un lien de rÃ©initialisation a Ã©tÃ© envoyÃ©.",
    loginBtn: "Se connecter",
    signupBtn: "CrÃ©er un compte",
    signupDoneMsg: "Inscription effectuÃ©e. VÃ©rifiez votre boÃ®te mail si la confirmation est activÃ©e.",
    connectedAs: "ConnectÃ© en tant que",
    tokensRemainingLabel: "Jetons restants",
    tokensUsedLabel: "utilisÃ©s",
    docLink: "Documentation",
    profileLink: "Profil & ClÃ©s API",
    logout: "DÃ©connexion",
    historyTitle: "Historique des dÃ©bats",
    noHistory: "Aucun dÃ©bat enregistrÃ© pour le moment.",
    modeDebate: "DÃ©bat",
    modeDialogue: "Duel",
    statusLabel: "Statut",
    clickToLoad: "cliquer pour charger",
    deleteDebateTitle: "Supprimer ce dÃ©bat",
    newTopicTitle: "Nouveau sujet de dÃ©bat",
    modeLabel: "Mode",
    topicPlaceholder: "Ex. : L'intelligence artificielle gÃ©nÃ©rale peut-elle possÃ©der une conscience phÃ©nomÃ©nale ?",
    surpriseBtn: "Surprends-moi !",
    surpriseTopics: [
      "L'intelligence artificielle gÃ©nÃ©rale peut-elle possÃ©der une conscience phÃ©nomÃ©nale ?",
      "Faut-il encadrer strictement la consommation Ã©nergÃ©tique des centres de calcul IA ?",
      "La dÃ©mocratie reprÃ©sentative est-elle encore adaptÃ©e aux crises globales ?",
      "Le libre arbitre est-il compatible avec le dÃ©terminisme physique ?",
      "Les mathÃ©matiques sont-elles inventÃ©es par l'esprit humain ou dÃ©couvertes ?",
    ],
    autoClassifyLabel: "Classification automatique par l'orchestrateur",
    autoClassifyHint: "DÃ©terminÃ©e Ã  partir de votre sujet au lancement",
    taxonomySummaryLabel: "RÃ©fÃ©rentiel (5 domaines)",
    taxonomySummaryValue: "Philosophie & Ã‰thique Â· Politique, GÃ©opolitique & SociÃ©tÃ© Â· Sciences exactes & MathÃ©matiques Â· Technologie & Futur du travail Â· Culture, Histoire & Religions",
    participantsLabel: "Nombre de participants",
    participantsOption: (n) => `${n} IA participantes`,
    challengesLabel: "Nombre de relances de l'orchestrateur",
    challengesOption: (n) => (n === 0 ? "0 relance (1 tour)" : n === 1 ? "1 relance (2 tours)" : `${n} relances`),
    dialogueTurnsLabel: "Nombre de tours de parole (duel)",
    dialogueTurnsOption: (n) => `${n} tours (${n * 2} interventions)`,
    orchestratorTimeoutLabel: "Timeout orchestrateur",
    participantTimeoutLabel: "Timeout participants",
    modelModeLabel: "SÃ©lection des modÃ¨les participants",
    modelModeAuto: "Automatique (modÃ¨les gratuits disponibles)",
    modelModeManual: "Choix manuel par participant",
    participantModelLabel: (label) => `ModÃ¨le ${label}`,
    launchBtn: "Lancer le dÃ©bat",
    runningBtn: "Orchestration en cours...",
    framingTitle: "Cadrage posÃ© par l'orchestrateur",
    dialogueTurnLabel: (round, model) => `Ã‰change ${round} Â· ${model}`,
    turn1Label: "Tour 1 â€” Position initiale",
    waitingTurn1: "En attente du Tour 1...",
    turn2Label: "Tour 2 â€” RÃ©ponse Ã  la relance",
    thinkingLabel: "RÃ©flexion...",
    followUpTitle: "Relance critique de l'orchestrateur",
    summaryTitle: "SynthÃ¨se de l'orchestrateur",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} jetons`,
    errMissingTopic: "Veuillez saisir un sujet de dÃ©bat.",
    errSessionExpired: "Session expirÃ©e, veuillez vous reconnecter.",
    errMissingKeys: "ClÃ©s API manquantes : configurez vos clÃ©s Gemini et OpenRouter dans Profil & ClÃ©s API.",
    backToArena: "Retour Ã  l'arÃ¨ne",
    docPageTitle: "Documentation â€” DÃ©bat IA",
    docPageSubtitle: "Architecture multi-IA, modes d'Ã©change, contrÃ´le des temps d'exÃ©cution et sÃ©curitÃ©.",
    docPurposeTitle: "1. Objectif de la plateforme",
    docPurposeBody: "DÃ©bat IA met en scÃ¨ne plusieurs modÃ¨les d'intelligence artificielle autour d'un thÃ¨me structurÃ© par un orchestrateur afin d'explorer les convergences, les tensions argumentatives et les limites de chaque perspective.",
    docModesTitle: "2. Modes disponibles",
    docModesDebate: "Mode DÃ©bat : un orchestrateur pose le cadrage, plusieurs IA dÃ©fendent leurs positions sur un ou plusieurs tours, puis l'orchestrateur produit une relance critique et une synthÃ¨se structurÃ©e.",
    docModesDialogue: "Mode Duel : un Ã©change direct et vif en plusieurs tours entre 2 IA sur un thÃ¨me choisi ou gÃ©nÃ©rÃ© alÃ©atoirement.",
    docControlsTitle: "3. RÃ©glages et timeouts",
    docControlsBody: "Vous pouvez ajuster le nombre de participants, le nombre de relances ou d'Ã©changes, le mode de sÃ©lection des modÃ¨les ainsi que les dÃ©lais maximum (timeouts) de l'orchestrateur et des participants.",
    docSecurityTitle: "4. ConfidentialitÃ© et clÃ©s API",
    docSecurityBody: "Vos clÃ©s API Gemini et OpenRouter sont chiffrÃ©es avant stockage et utilisÃ©es uniquement pour exÃ©cuter vos requÃªtes de dÃ©bat et suivre votre consommation de jetons.",
    guidePageTitle: "Guide d'obtention des clÃ©s API",
    guidePageSubtitle: "Obtenez gratuitement vos clÃ©s Google AI Studio (Gemini) et OpenRouter en quelques minutes.",
    guideGeminiTitle: "1. ClÃ© API Google Gemini",
    guideGeminiStep1Prefix: "Rendez-vous sur ",
    guideGeminiStep1Suffix: " et connectez-vous avec votre compte Google.",
    guideGeminiStep2: "Acceptez les conditions d'utilisation si demandÃ©.",
    guideGeminiStep3Prefix: "Cliquez sur Â« Get API key Â» puis sur Â« Create API key Â» dans ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Copiez la clÃ© gÃ©nÃ©rÃ©e (commenÃ§ant par AIza...) et collez-la dans Profil & ClÃ©s API.",
    guideOpenRouterTitle: "2. ClÃ© API OpenRouter",
    guideOpenRouterBadge: "ModÃ¨les gratuits supportÃ©s",
    guideOpenRouterStep1Prefix: "Rendez-vous sur ",
    guideOpenRouterStep1Suffix: " et crÃ©ez un compte ou connectez-vous.",
    guideOpenRouterStep2: "Ouvrez la section Keys / API Keys depuis le menu.",
    guideOpenRouterStep3Prefix: "Cliquez sur Â« Create Key Â» sur ",
    guideOpenRouterStep3Suffix: " et donnez-lui un nom.",
    guideOpenRouterStep4: "Copiez la clÃ© (commenÃ§ant par sk-or-...) et collez-la dans Profil & ClÃ©s API.",
    guideTipTitle: "Conseil pratique",
    guideTipBody: "En sÃ©lection automatique, l'application interroge les modÃ¨les gratuits disponibles sur OpenRouter et utilise Gemini pour l'orchestration avec repli automatique en cas de limite temporaire.",
    profileTitle: "Profil & ClÃ©s API",
    profileSubtitle: "GÃ©rez votre budget de jetons et vos clÃ©s d'accÃ¨s aux modÃ¨les.",
    guideShortLink: "Guide des clÃ©s API",
    resetTokenCounterBtn: "RÃ©initialiser le compteur",
    tokenBudgetLabel: "Budget total de jetons",
    apiKeysTitle: "ClÃ©s API (Gemini & OpenRouter)",
    encryptionBadge: "ChiffrÃ© au repos",
    geminiKeyLabel: "ClÃ© API Google Gemini",
    openrouterKeyLabel: "ClÃ© API OpenRouter",
    saveProfileBtn: "Enregistrer le profil",
    profileSavedMsg: "Profil et clÃ©s API enregistrÃ©s avec succÃ¨s.",
    resetPageTitle: "RÃ©initialiser le mot de passe",
    resetPageSubtitle: "DÃ©finissez un nouveau mot de passe pour votre compte.",
    resetInvalidSessionErr: "Lien de rÃ©initialisation invalide ou expirÃ©. Demandez un nouveau lien depuis la page de connexion.",
    newPasswordLabel: "Nouveau mot de passe",
    confirmPasswordLabel: "Confirmer le mot de passe",
    updatePasswordBtn: "Mettre Ã  jour le mot de passe",
    passwordTooShortErr: "Le mot de passe doit contenir au moins 6 caractÃ¨res.",
    passwordMismatchErr: "Les deux mots de passe ne correspondent pas.",
    passwordUpdatedMsg: "Mot de passe mis Ã  jour avec succÃ¨s. Redirection vers l'arÃ¨ne...",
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
    taxonomySummaryValue: "Philosophy & Ethics Â· Politics, Geopolitics & Society Â· Exact Sciences & Mathematics Â· Technology & Future of Work Â· Culture, History & Religions",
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
    dialogueTurnLabel: (round, model) => `Exchange ${round} Â· ${model}`,
    turn1Label: "Round 1 â€” Initial position",
    waitingTurn1: "Waiting for Round 1...",
    turn2Label: "Round 2 â€” Response to follow-up",
    thinkingLabel: "Thinking...",
    followUpTitle: "Orchestrator critical follow-up",
    summaryTitle: "Orchestrator synthesis",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} tokens`,
    errMissingTopic: "Please enter a debate topic.",
    errSessionExpired: "Session expired, please sign in again.",
    errMissingKeys: "Missing API keys: configure your Gemini and OpenRouter keys in Profile & API Keys.",
    backToArena: "Back to arena",
    docPageTitle: "Documentation â€” DÃ©bat IA",
    docPageSubtitle: "Multi-AI architecture, exchange modes, runtime controls, and security.",
    docPurposeTitle: "1. Platform Purpose",
    docPurposeBody: "DÃ©bat IA brings together multiple AI models around a topic structured by an orchestrator to explore convergences, argumentative tensions, and limits of each viewpoint.",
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
    guideGeminiStep3Prefix: "Click Â« Get API key Â» then Â« Create API key Â» in ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Copy the generated key (starting with AIza...) and paste it into Profile & API Keys.",
    guideOpenRouterTitle: "2. OpenRouter API Key",
    guideOpenRouterBadge: "Free models supported",
    guideOpenRouterStep1Prefix: "Go to ",
    guideOpenRouterStep1Suffix: " and create an account or sign in.",
    guideOpenRouterStep2: "Open the Keys / API Keys section from the menu.",
    guideOpenRouterStep3Prefix: "Click Â« Create Key Â» on ",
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
    resetEmailTitle: "Passwort zurÃ¼cksetzen",
    resetEmailSubtitle: "Geben Sie Ihre E-Mail-Adresse ein, um einen sicheren Link zu erhalten.",
    sendResetEmailBtn: "Link senden",
    cancelResetBtn: "Abbrechen",
    resetEmailMissingMsg: "Bitte geben Sie eine E-Mail-Adresse ein.",
    resetEmailSentMsg: "Falls ein Konto mit dieser E-Mail existiert, wurde ein Link zum ZurÃ¼cksetzen gesendet.",
    loginBtn: "Anmelden",
    signupBtn: "Registrieren",
    signupDoneMsg: "Registrierung abgeschlossen. PrÃ¼fen Sie Ihr Postfach, falls eine BestÃ¤tigung nÃ¶tig ist.",
    connectedAs: "Angemeldet als",
    tokensRemainingLabel: "Verbleibende Tokens",
    tokensUsedLabel: "verbraucht",
    docLink: "Dokumentation",
    profileLink: "Profil & API-SchlÃ¼ssel",
    logout: "Abmelden",
    historyTitle: "Debattenverlauf",
    noHistory: "Noch keine gespeicherten Debatten.",
    modeDebate: "Debatte",
    modeDialogue: "Duell",
    statusLabel: "Status",
    clickToLoad: "zum Laden klicken",
    deleteDebateTitle: "Diese Debatte lÃ¶schen",
    newTopicTitle: "Neues Debattenthema",
    modeLabel: "Modus",
    topicPlaceholder: "Z. B.: Kann kÃ¼nstliche allgemeine Intelligenz phÃ¤nomenales Bewusstsein besitzen?",
    surpriseBtn: "Ãœberrasch mich!",
    surpriseTopics: [
      "Kann kÃ¼nstliche allgemeine Intelligenz phÃ¤nomenales Bewusstsein besitzen?",
      "Sollte der Energieverbrauch von KI-Rechenzentren streng reguliert werden?",
      "Ist die reprÃ¤sentative Demokratie globalen Krisen noch gewachsen?",
      "Ist der freie Wille mit physikalischem Determinismus vereinbar?",
      "Wird Mathematik vom menschlichen Geist erfunden oder entdeckt?",
    ],
    autoClassifyLabel: "Automatische Klassifikation durch den Orchestrator",
    autoClassifyHint: "Wird beim Start aus Ihrem Thema ermittelt",
    taxonomySummaryLabel: "Taxonomie (5 Bereiche)",
    taxonomySummaryValue: "Philosophie & Ethik Â· Politik, Geopolitik & Gesellschaft Â· Exakte Wissenschaften & Mathematik Â· Technologie & Zukunft der Arbeit Â· Kultur, Geschichte & Religionen",
    participantsLabel: "Anzahl der Teilnehmer",
    participantsOption: (n) => `${n} teilnehmende KIs`,
    challengesLabel: "Nachfragen des Orchestrators",
    challengesOption: (n) => (n === 0 ? "0 Nachfragen (1 Runde)" : n === 1 ? "1 Nachfrage (2 Runden)" : `${n} Nachfragen`),
    dialogueTurnsLabel: "Rederunden (Duell)",
    dialogueTurnsOption: (n) => `${n} Runden (${n * 2} BeitrÃ¤ge)`,
    orchestratorTimeoutLabel: "Orchestrator-Timeout",
    participantTimeoutLabel: "Teilnehmer-Timeout",
    modelModeLabel: "Auswahl der Teilnehmermodelle",
    modelModeAuto: "Automatisch (verfÃ¼gbare kostenlose Modelle)",
    modelModeManual: "Manuelle Auswahl pro Teilnehmer",
    participantModelLabel: (label) => `Modell ${label}`,
    launchBtn: "Debatte starten",
    runningBtn: "Orchestrierung lÃ¤uft...",
    framingTitle: "Rahmung durch den Orchestrator",
    dialogueTurnLabel: (round, model) => `Austausch ${round} Â· ${model}`,
    turn1Label: "Runde 1 â€” Ausgangsposition",
    waitingTurn1: "Warte auf Runde 1...",
    turn2Label: "Runde 2 â€” Antwort auf Nachfrage",
    thinkingLabel: "Ãœberlegt...",
    followUpTitle: "Kritische Nachfrage des Orchestrators",
    summaryTitle: "Synthese des Orchestrators",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} Tokens`,
    errMissingTopic: "Bitte geben Sie ein Debattenthema ein.",
    errSessionExpired: "Sitzung abgelaufen, bitte erneut anmelden.",
    errMissingKeys: "Fehlende API-SchlÃ¼ssel: Konfigurieren Sie Gemini und OpenRouter unter Profil & API-SchlÃ¼ssel.",
    backToArena: "ZurÃ¼ck zur Arena",
    docPageTitle: "Dokumentation â€” DÃ©bat IA",
    docPageSubtitle: "Multi-KI-Architektur, Austauschmodi, Laufzeitsteuerung und Sicherheit.",
    docPurposeTitle: "1. Ziel der Plattform",
    docPurposeBody: "DÃ©bat IA bringt mehrere KI-Modelle um ein vom Orchestrator strukturiertes Thema zusammen, um Gemeinsamkeiten, argumentative Spannungen und Grenzen jeder Perspektive auszuloten.",
    docModesTitle: "2. VerfÃ¼gbare Modi",
    docModesDebate: "Debatten-Modus: Ein Orchestrator setzt den Rahmen, mehrere KIs argumentieren Ã¼ber eine oder mehrere Runden, und der Orchestrator liefert eine kritische Nachfrage sowie eine strukturierte Synthese.",
    docModesDialogue: "Duell-Modus: Ein direkter Austausch Ã¼ber mehrere Runden zwischen 2 KIs zu einem gewÃ¤hlten oder zufÃ¤lligen Thema.",
    docControlsTitle: "3. Einstellungen und Timeouts",
    docControlsBody: "Sie kÃ¶nnen Teilnehmerzahl, Nachfragen oder Runden, Modellauswahl sowie maximale Timeouts fÃ¼r Orchestrator und Teilnehmer anpassen.",
    docSecurityTitle: "4. Datenschutz und API-SchlÃ¼ssel",
    docSecurityBody: "Ihre Gemini- und OpenRouter-API-SchlÃ¼ssel werden verschlÃ¼sselt gespeichert und ausschlieÃŸlich fÃ¼r Ihre Debattenanfragen und Token-ZÃ¤hler verwendet.",
    guidePageTitle: "Leitfaden fÃ¼r API-SchlÃ¼ssel",
    guidePageSubtitle: "Erhalten Sie Ihre kostenlosen Google AI Studio (Gemini)- und OpenRouter-SchlÃ¼ssel in wenigen Minuten.",
    guideGeminiTitle: "1. Google Gemini API-SchlÃ¼ssel",
    guideGeminiStep1Prefix: "Gehen Sie zu ",
    guideGeminiStep1Suffix: " und melden Sie sich mit Ihrem Google-Konto an.",
    guideGeminiStep2: "Akzeptieren Sie bei Bedarf die Nutzungsbedingungen.",
    guideGeminiStep3Prefix: "Klicken Sie auf Â« Get API key Â» und dann auf Â« Create API key Â» in ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Kopieren Sie den SchlÃ¼ssel (beginnend mit AIza...) und fÃ¼gen Sie ihn unter Profil & API-SchlÃ¼ssel ein.",
    guideOpenRouterTitle: "2. OpenRouter API-SchlÃ¼ssel",
    guideOpenRouterBadge: "Kostenlose Modelle unterstÃ¼tzt",
    guideOpenRouterStep1Prefix: "Gehen Sie zu ",
    guideOpenRouterStep1Suffix: " und erstellen Sie ein Konto oder melden Sie sich an.",
    guideOpenRouterStep2: "Ã–ffnen Sie im MenÃ¼ den Bereich Keys / API Keys.",
    guideOpenRouterStep3Prefix: "Klicken Sie auf Â« Create Key Â» auf ",
    guideOpenRouterStep3Suffix: " und vergeben Sie einen Namen.",
    guideOpenRouterStep4: "Kopieren Sie den SchlÃ¼ssel (beginnend mit sk-or-...) und fÃ¼gen Sie ihn unter Profil & API-SchlÃ¼ssel ein.",
    guideTipTitle: "Praktischer Tipp",
    guideTipBody: "Im automatischen Modus nutzt die App verfÃ¼gbare kostenlose OpenRouter-Modelle und Gemini fÃ¼r die Orchestrierung mit automatischem Ausweichen bei temporÃ¤ren Limits.",
    profileTitle: "Profil & API-SchlÃ¼ssel",
    profileSubtitle: "Verwalten Sie Ihr Token-Budget und Ihre Modell-ZugangsschlÃ¼ssel.",
    guideShortLink: "API-SchlÃ¼ssel-Leitfaden",
    resetTokenCounterBtn: "ZÃ¤hler zurÃ¼cksetzen",
    tokenBudgetLabel: "Gesamtes Token-Budget",
    apiKeysTitle: "API-SchlÃ¼ssel (Gemini & OpenRouter)",
    encryptionBadge: "VerschlÃ¼sselt gespeichert",
    geminiKeyLabel: "Google Gemini API-SchlÃ¼ssel",
    openrouterKeyLabel: "OpenRouter API-SchlÃ¼ssel",
    saveProfileBtn: "Profil speichern",
    profileSavedMsg: "Profil und API-SchlÃ¼ssel erfolgreich gespeichert.",
    resetPageTitle: "Passwort zurÃ¼cksetzen",
    resetPageSubtitle: "Legen Sie ein neues Passwort fÃ¼r Ihr Konto fest.",
    resetInvalidSessionErr: "UngÃ¼ltiger oder abgelaufener Link. Fordern Sie auf der Anmeldeseite einen neuen Link an.",
    newPasswordLabel: "Neues Passwort",
    confirmPasswordLabel: "Passwort bestÃ¤tigen",
    updatePasswordBtn: "Passwort aktualisieren",
    passwordTooShortErr: "Das Passwort muss mindestens 6 Zeichen lang sein.",
    passwordMismatchErr: "Die beiden PasswÃ¶rter stimmen nicht Ã¼berein.",
    passwordUpdatedMsg: "Passwort erfolgreich aktualisiert. Weiterleitung zur Arena...",
  },
  es: {
    uiLangLabel: "Idioma",
    loginSubtitle: "Inicia sesiÃ³n para lanzar debates multi-IA.",
    googleBtn: "Continuar con Google",
    emailSectionTitle: "O con correo electrÃ³nico y contraseÃ±a",
    emailPlaceholder: "Correo electrÃ³nico",
    passwordPlaceholder: "ContraseÃ±a (mÃ­n. 6 caracteres)",
    forgotPasswordBtn: "Â¿Olvidaste tu contraseÃ±a?",
    resetEmailTitle: "Restablecer contraseÃ±a",
    resetEmailSubtitle: "Introduce tu correo electrÃ³nico para recibir un enlace seguro.",
    sendResetEmailBtn: "Enviar enlace",
    cancelResetBtn: "Cancelar",
    resetEmailMissingMsg: "Por favor, introduce un correo electrÃ³nico.",
    resetEmailSentMsg: "Si existe una cuenta con este correo, se ha enviado un enlace de restablecimiento.",
    loginBtn: "Iniciar sesiÃ³n",
    signupBtn: "Crear cuenta",
    signupDoneMsg: "Registro completado. Revisa tu correo si la confirmaciÃ³n estÃ¡ activa.",
    connectedAs: "Conectado como",
    tokensRemainingLabel: "Tokens restantes",
    tokensUsedLabel: "usados",
    docLink: "DocumentaciÃ³n",
    profileLink: "Perfil y Claves API",
    logout: "Cerrar sesiÃ³n",
    historyTitle: "Historial de debates",
    noHistory: "AÃºn no hay debates guardados.",
    modeDebate: "Debate",
    modeDialogue: "Duelo",
    statusLabel: "Estado",
    clickToLoad: "clic para cargar",
    deleteDebateTitle: "Eliminar este debate",
    newTopicTitle: "Nuevo tema de debate",
    modeLabel: "Modo",
    topicPlaceholder: "Ej.: Â¿Puede la inteligencia artificial general poseer conciencia fenomÃ©nica?",
    surpriseBtn: "Â¡SorprÃ©ndeme!",
    surpriseTopics: [
      "Â¿Puede la inteligencia artificial general poseer conciencia fenomÃ©nica?",
      "Â¿Debe regularse estrictamente el consumo energÃ©tico de los centros de datos de IA?",
      "Â¿Sigue adaptada la democracia representativa a las crisis globales?",
      "Â¿Es compatible el libre albedrÃ­o con el determinismo fÃ­sico?",
      "Â¿Las matemÃ¡ticas se inventan en la mente humana o se descubren?",
    ],
    autoClassifyLabel: "ClasificaciÃ³n automÃ¡tica por el orquestador",
    autoClassifyHint: "Determinada a partir de tu tema al iniciar",
    taxonomySummaryLabel: "TaxonomÃ­a (5 dominios)",
    taxonomySummaryValue: "FilosofÃ­a y Ã‰tica Â· PolÃ­tica, GeopolÃ­tica y Sociedad Â· Ciencias exactas y MatemÃ¡ticas Â· TecnologÃ­a y Futuro del trabajo Â· Cultura, Historia y Religiones",
    participantsLabel: "NÃºmero de participantes",
    participantsOption: (n) => `${n} IA participantes`,
    challengesLabel: "Repreguntas del orquestador",
    challengesOption: (n) => (n === 0 ? "0 repreguntas (1 ronda)" : n === 1 ? "1 repregunta (2 rondas)" : `${n} repreguntas`),
    dialogueTurnsLabel: "Turnos de palabra (duelo)",
    dialogueTurnsOption: (n) => `${n} turnos (${n * 2} intervenciones)`,
    orchestratorTimeoutLabel: "Timeout del orquestador",
    participantTimeoutLabel: "Timeout de participantes",
    modelModeLabel: "SelecciÃ³n de modelos participantes",
    modelModeAuto: "AutomÃ¡tico (modelos gratuitos disponibles)",
    modelModeManual: "SelecciÃ³n manual por participante",
    participantModelLabel: (label) => `Modelo ${label}`,
    launchBtn: "Lanzar debate",
    runningBtn: "Orquestando...",
    framingTitle: "Planteamiento del orquestador",
    dialogueTurnLabel: (round, model) => `Intercambio ${round} Â· ${model}`,
    turn1Label: "Ronda 1 â€” Postura inicial",
    waitingTurn1: "Esperando Ronda 1...",
    turn2Label: "Ronda 2 â€” Respuesta a la repregunta",
    thinkingLabel: "Pensando...",
    followUpTitle: "Repregunta crÃ­tica del orquestador",
    summaryTitle: "SÃ­ntesis del orquestador",
    tokensCallBadge: (tokens) => `${tokens.toLocaleString()} tokens`,
    errMissingTopic: "Por favor, introduce un tema de debate.",
    errSessionExpired: "SesiÃ³n caducada, vuelve a iniciar sesiÃ³n.",
    errMissingKeys: "Faltan claves API: configura Gemini y OpenRouter en Perfil y Claves API.",
    backToArena: "Volver a la arena",
    docPageTitle: "DocumentaciÃ³n â€” DÃ©bat IA",
    docPageSubtitle: "Arquitectura multi-IA, modos de intercambio, control de tiempos y seguridad.",
    docPurposeTitle: "1. Objetivo de la plataforma",
    docPurposeBody: "DÃ©bat IA reÃºne a varios modelos de IA en torno a un tema estructurado por un orquestador para explorar convergencias, tensiones argumentativas y lÃ­mites de cada postura.",
    docModesTitle: "2. Modos disponibles",
    docModesDebate: "Modo Debate: un orquestador fija el planteamiento, varias IA argumentan en una o mÃ¡s rondas y el orquestador elabora una repregunta crÃ­tica y una sÃ­ntesis estructurada.",
    docModesDialogue: "Modo Duelo: un intercambio Ã¡gil en varios turnos entre 2 IA sobre un tema elegido o generado aleatoriamente.",
    docControlsTitle: "3. Ajustes y timeouts",
    docControlsBody: "Puedes ajustar el nÃºmero de participantes, repreguntas o turnos, el modo de selecciÃ³n de modelos y los tiempos mÃ¡ximos (timeouts) del orquestador y los participantes.",
    docSecurityTitle: "4. Privacidad y claves API",
    docSecurityBody: "Tus claves API de Gemini y OpenRouter se cifran en reposo y se usan Ãºnicamente para ejecutar tus consultas de debate y registrar el consumo de tokens.",
    guidePageTitle: "GuÃ­a para obtener claves API",
    guidePageSubtitle: "ObtÃ©n tus claves gratuitas de Google AI Studio (Gemini) y OpenRouter en pocos minutos.",
    guideGeminiTitle: "1. Clave API de Google Gemini",
    guideGeminiStep1Prefix: "Ve a ",
    guideGeminiStep1Suffix: " e inicia sesiÃ³n con tu cuenta de Google.",
    guideGeminiStep2: "Acepta los tÃ©rminos de servicio si se solicita.",
    guideGeminiStep3Prefix: "Haz clic en Â« Get API key Â» y luego en Â« Create API key Â» en ",
    guideGeminiStep3Suffix: ".",
    guideGeminiStep4: "Copia la clave generada (empieza por AIza...) y pÃ©gala en Perfil y Claves API.",
    guideOpenRouterTitle: "2. Clave API de OpenRouter",
    guideOpenRouterBadge: "Modelos gratuitos compatibles",
    guideOpenRouterStep1Prefix: "Ve a ",
    guideOpenRouterStep1Suffix: " y crea una cuenta o inicia sesiÃ³n.",
    guideOpenRouterStep2: "Abre la secciÃ³n Keys / API Keys desde el menÃº.",
    guideOpenRouterStep3Prefix: "Haz clic en Â« Create Key Â» en ",
    guideOpenRouterStep3Suffix: " y asÃ­gnale un nombre.",
    guideOpenRouterStep4: "Copia la clave (empieza por sk-or-...) y pÃ©gala en Perfil y Claves API.",
    guideTipTitle: "Consejo prÃ¡ctico",
    guideTipBody: "En modo automÃ¡tico, la aplicaciÃ³n consulta los modelos gratuitos disponibles en OpenRouter y usa Gemini para la orquestaciÃ³n con respaldo automÃ¡tico ante lÃ­mites temporales.",
    profileTitle: "Perfil y Claves API",
    profileSubtitle: "Gestiona tu presupuesto de tokens y tus claves de acceso a modelos.",
    guideShortLink: "GuÃ­a de claves API",
    resetTokenCounterBtn: "Reiniciar contador",
    tokenBudgetLabel: "Presupuesto total de tokens",
    apiKeysTitle: "Claves API (Gemini y OpenRouter)",
    encryptionBadge: "Cifrado en reposo",
    geminiKeyLabel: "Clave API de Google Gemini",
    openrouterKeyLabel: "Clave API de OpenRouter",
    saveProfileBtn: "Guardar perfil",
    profileSavedMsg: "Perfil y claves API guardados correctamente.",
    resetPageTitle: "Restablecer contraseÃ±a",
    resetPageSubtitle: "Define una nueva contraseÃ±a para tu cuenta.",
    resetInvalidSessionErr: "Enlace de restablecimiento no vÃ¡lido o caducado. Solicita uno nuevo desde la pÃ¡gina de inicio de sesiÃ³n.",
    newPasswordLabel: "Nueva contraseÃ±a",
    confirmPasswordLabel: "Confirmar contraseÃ±a",
    updatePasswordBtn: "Actualizar contraseÃ±a",
    passwordTooShortErr: "La contraseÃ±a debe tener al menos 6 caracteres.",
    passwordMismatchErr: "Ambas contraseÃ±as no coinciden.",
    passwordUpdatedMsg: "ContraseÃ±a actualizada correctamente. Redirigiendo a la arena...",
  },
};