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
  },
};