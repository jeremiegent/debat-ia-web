export type UiLang = "fr" | "en" | "de" | "es";

export const UI_TEXT: Record<
  UiLang,
  {
    appTitle: string;
    connectedAs: string;
    logout: string;
    guideLink: string;
    guideShortLink: string;
    apiKeysTitle: string;
    geminiKeyLabel: string;
    openrouterKeyLabel: string;
    saveKeysBtn: string;
    keysSavedMsg: string;
    historyTitle: string;
    noHistory: string;
    clickToLoad: string;
    statusLabel: string;
    newTopicTitle: string;
    topicPlaceholder: string;
    participantsLabel: string;
    participantsOption: (n: number) => string;
    uiLangLabel: string;
    orchestratorTimeoutLabel: string;
    participantTimeoutLabel: string;
    modelModeLabel: string;
    modelModeAuto: string;
    modelModeManual: string;
    participantModelLabel: (label: string) => string;
    launchBtn: string;
    runningBtn: string;
    step1: string;
    step2: (n: number) => string;
    step3: string;
    step4: (n: number) => string;
    step5: string;
    doneMsg: string;
    framingTitle: string;
    turn1Label: string;
    turn2Label: string;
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
    errMissingTopic: string;
    errMissingKeys: string;
    errSessionExpired: string;
  }
> = {
  fr: {
    appTitle: "Arène de Débat Multi-IA",
    connectedAs: "Connecté en tant que",
    logout: "Déconnexion",
    guideLink: "Guide clés API gratuites",
    guideShortLink: "Aide pas à pas",
    apiKeysTitle: "Mes clés API gratuites",
    geminiKeyLabel: "Clé Google AI Studio (Gemini)",
    openrouterKeyLabel: "Clé OpenRouter",
    saveKeysBtn: "Enregistrer les clés",
    keysSavedMsg: "Clés API enregistrées dans ton navigateur.",
    historyTitle: "Débats enregistrés",
    noHistory: "Aucun débat enregistré pour le moment.",
    clickToLoad: "Cliquer pour charger",
    statusLabel: "Statut",
    newTopicTitle: "Nouvelle idée ou problématique",
    topicPlaceholder:
      "Ex. : Le libre arbitre est-il compatible avec le déterminisme biologique ?",
    participantsLabel: "Participants :",
    participantsOption: (n) => `${n} modèles (parallèle)`,
    uiLangLabel: "Langue interface :",
    orchestratorTimeoutLabel: "Timeout Orchestrateur",
    participantTimeoutLabel: "Timeout Participants",
    modelModeLabel: "Sélection modèles gratuits",
    modelModeAuto: "Automatique (disponibilité au moment de l'exécution)",
    modelModeManual: "Manuel (forcer le choix des modèles)",
    participantModelLabel: (label) => `${label} — modèle`,
    launchBtn: "Lancer le débat",
    runningBtn: "Orchestration en cours...",
    step1: "1/5 — Création du débat et cadrage par Gemini...",
    step2: (n) => `2/5 — Tour 1 en parallèle (${n} participants)...`,
    step3: "3/5 — Gemini analyse les perspectives et prépare la relance...",
    step4: (n) => `4/5 — Tour 2 en parallèle (${n} participants)...`,
    step5: "5/5 — Rédaction de la synthèse et de l'état du consensus...",
    doneMsg: "Débat terminé et archivé.",
    framingTitle: "1. Problématique posée par Gemini",
    turn1Label: "Tour 1",
    turn2Label: "Tour 2 (Réponse à la relance)",
    waitingTurn1: "En attente de la contribution du Tour 1...",
    thinkingLabel: "Réflexion en cours...",
    followUpTitle: "Relance critique du Chef d'orchestre",
    summaryTitle: "Rapport de synthèse et état du consensus",
    loginTitle: "Arène de Débat Multi-IA",
    loginSubtitle:
      "Connecte-toi pour lancer et archiver des confrontations argumentées entre modèles.",
    googleBtn: "Continuer avec Google",
    emailSectionTitle: "Ou avec un compte e-mail gratuit :",
    emailPlaceholder: "adresse@exemple.com",
    passwordPlaceholder: "Mot de passe",
    loginBtn: "Connexion",
    signupBtn: "Créer un compte",
    signupDoneMsg: "Compte créé. Vérifie ta boîte mail si nécessaire.",
    errMissingTopic: "Saisis un sujet à faire débattre.",
    errMissingKeys:
      "Renseigne et enregistre tes clés Gemini et OpenRouter d'abord (consulte le guide si besoin).",
    errSessionExpired: "Session expirée, reconnecte-toi.",
  },
  en: {
    appTitle: "Multi-AI Debate Arena",
    connectedAs: "Signed in as",
    logout: "Sign out",
    guideLink: "Free API keys guide",
    guideShortLink: "Step-by-step help",
    apiKeysTitle: "My free API keys",
    geminiKeyLabel: "Google AI Studio Key (Gemini)",
    openrouterKeyLabel: "OpenRouter Key",
    saveKeysBtn: "Save keys",
    keysSavedMsg: "API keys saved in your browser.",
    historyTitle: "Saved debates",
    noHistory: "No saved debates yet.",
    clickToLoad: "Click to load",
    statusLabel: "Status",
    newTopicTitle: "New idea or problem statement",
    topicPlaceholder:
      "E.g.: Is free will compatible with biological determinism?",
    participantsLabel: "Participants:",
    participantsOption: (n) => `${n} models (parallel)`,
    uiLangLabel: "Interface language:",
    orchestratorTimeoutLabel: "Orchestrator Timeout",
    participantTimeoutLabel: "Participants Timeout",
    modelModeLabel: "Free models selection",
    modelModeAuto: "Automatic (detect available models at runtime)",
    modelModeManual: "Manual (force specific models)",
    participantModelLabel: (label) => `${label} — model`,
    launchBtn: "Start debate",
    runningBtn: "Orchestrating...",
    step1: "1/5 — Creating debate and framing by Gemini...",
    step2: (n) => `2/5 — Round 1 in parallel (${n} participants)...`,
    step3: "3/5 — Gemini analyzes viewpoints and prepares follow-up...",
    step4: (n) => `4/5 — Round 2 in parallel (${n} participants)...`,
    step5: "5/5 — Writing synthesis and consensus report...",
    doneMsg: "Debate completed and archived.",
    framingTitle: "1. Problem statement framed by Gemini",
    turn1Label: "Round 1",
    turn2Label: "Round 2 (Reply to follow-up)",
    waitingTurn1: "Waiting for Round 1 contribution...",
    thinkingLabel: "Thinking...",
    followUpTitle: "Critical follow-up by the Orchestrator",
    summaryTitle: "Synthesis report & consensus state",
    loginTitle: "Multi-AI Debate Arena",
    loginSubtitle:
      "Sign in to launch and archive structured debates across multiple models.",
    googleBtn: "Continue with Google",
    emailSectionTitle: "Or with a free email account:",
    emailPlaceholder: "name@example.com",
    passwordPlaceholder: "Password",
    loginBtn: "Sign in",
    signupBtn: "Create account",
    signupDoneMsg: "Account created. Check your inbox if confirmation is required.",
    errMissingTopic: "Enter a topic to debate.",
    errMissingKeys:
      "Enter and save your Gemini and OpenRouter keys first (check the guide if needed).",
    errSessionExpired: "Session expired, please sign in again.",
  },
  de: {
    appTitle: "Multi-KI-Debattenarena",
    connectedAs: "Angemeldet als",
    logout: "Abmelden",
    guideLink: "Anleitung kostenlose API-Keys",
    guideShortLink: "Schritt-für-Schritt-Hilfe",
    apiKeysTitle: "Meine kostenlosen API-Keys",
    geminiKeyLabel: "Google AI Studio Key (Gemini)",
    openrouterKeyLabel: "OpenRouter Key",
    saveKeysBtn: "Keys speichern",
    keysSavedMsg: "API-Keys im Browser gespeichert.",
    historyTitle: "Gespeicherte Debatten",
    noHistory: "Noch keine gespeicherten Debatten.",
    clickToLoad: "Zum Laden klicken",
    statusLabel: "Status",
    newTopicTitle: "Neue Idee oder Fragestellung",
    topicPlaceholder:
      "Z. B.: Ist der freie Wille mit biologischem Determinismus vereinbar?",
    participantsLabel: "Teilnehmer:",
    participantsOption: (n) => `${n} Modelle (parallel)`,
    uiLangLabel: "Oberflächensprache:",
    orchestratorTimeoutLabel: "Orchestrator-Timeout",
    participantTimeoutLabel: "Teilnehmer-Timeout",
    modelModeLabel: "Auswahl freier Modelle",
    modelModeAuto: "Automatisch (Verfügbarkeit zur Laufzeit prüfen)",
    modelModeManual: "Manuell (Modelle fest vorgeben)",
    participantModelLabel: (label) => `${label} — Modell`,
    launchBtn: "Debatte starten",
    runningBtn: "Orchestrierung läuft...",
    step1: "1/5 — Debatte wird erstellt und durch Gemini zugespitzt...",
    step2: (n) => `2/5 — Runde 1 parallel (${n} Teilnehmer)...`,
    step3: "3/5 — Gemini analysiert Perspektiven und formuliert Rückfragen...",
    step4: (n) => `4/5 — Runde 2 parallel (${n} Teilnehmer)...`,
    step5: "5/5 — Synthesebericht und Konsensstand werden erstellt...",
    doneMsg: "Debatte abgeschlossen und archiviert.",
    framingTitle: "1. Fragestellung durch Gemini",
    turn1Label: "Runde 1",
    turn2Label: "Runde 2 (Antwort auf Rückfrage)",
    waitingTurn1: "Wartet auf Beitrag aus Runde 1...",
    thinkingLabel: "Denkt nach...",
    followUpTitle: "Kritische Rückfrage des Orchestrators",
    summaryTitle: "Synthesebericht & Konsensstand",
    loginTitle: "Multi-KI-Debattenarena",
    loginSubtitle:
      "Melde dich an, um argumentierte Debatten zwischen Modellen zu starten und zu speichern.",
    googleBtn: "Mit Google fortfahren",
    emailSectionTitle: "Oder mit einem kostenlosen E-Mail-Konto:",
    emailPlaceholder: "name@beispiel.de",
    passwordPlaceholder: "Passwort",
    loginBtn: "Anmelden",
    signupBtn: "Konto erstellen",
    signupDoneMsg: "Konto erstellt. Prüfe ggf. dein Postfach zur Bestätigung.",
    errMissingTopic: "Gib ein Debattenthema ein.",
    errMissingKeys:
      "Gib zuerst deine Gemini- und OpenRouter-Keys ein und speichere sie (siehe Anleitung).",
    errSessionExpired: "Sitzung abgelaufen, bitte neu anmelden.",
  },
  es: {
    appTitle: "Arena de Debate Multi-IA",
    connectedAs: "Conectado como",
    logout: "Cerrar sesión",
    guideLink: "Guía claves API gratuitas",
    guideShortLink: "Ayuda paso a paso",
    apiKeysTitle: "Mis claves API gratuitas",
    geminiKeyLabel: "Clave Google AI Studio (Gemini)",
    openrouterKeyLabel: "Clave OpenRouter",
    saveKeysBtn: "Guardar claves",
    keysSavedMsg: "Claves API guardadas en tu navegador.",
    historyTitle: "Debates guardados",
    noHistory: "Aún no hay debates guardados.",
    clickToLoad: "Clic para cargar",
    statusLabel: "Estado",
    newTopicTitle: "Nueva idea o problemática",
    topicPlaceholder:
      "Ej.: ¿Es compatible el libre albedrío con el determinismo biológico?",
    participantsLabel: "Participantes:",
    participantsOption: (n) => `${n} modelos (paralelo)`,
    uiLangLabel: "Idioma interfaz:",
    orchestratorTimeoutLabel: "Timeout Orquestador",
    participantTimeoutLabel: "Timeout Participantes",
    modelModeLabel: "Selección modelos gratuitos",
    modelModeAuto: "Automático (detectar disponibilidad al ejecutar)",
    modelModeManual: "Manual (forzar elección de modelos)",
    participantModelLabel: (label) => `${label} — modelo`,
    launchBtn: "Iniciar debate",
    runningBtn: "Orquestando...",
    step1: "1/5 — Creando debate y encuadre por Gemini...",
    step2: (n) => `2/5 — Ronda 1 en paralelo (${n} participantes)...`,
    step3: "3/5 — Gemini analiza perspectivas y prepara la réplica...",
    step4: (n) => `4/5 — Ronda 2 en paralelo (${n} participantes)...`,
    step5: "5/5 — Redactando síntesis y estado del consenso...",
    doneMsg: "Debate finalizado y archivado.",
    framingTitle: "1. Problemática planteada por Gemini",
    turn1Label: "Ronda 1",
    turn2Label: "Ronda 2 (Respuesta a la réplica)",
    waitingTurn1: "Esperando la contribución de la Ronda 1...",
    thinkingLabel: "Pensando...",
    followUpTitle: "Réplica crítica del Orquestador",
    summaryTitle: "Informe de síntesis y estado del consenso",
    loginTitle: "Arena de Debate Multi-IA",
    loginSubtitle:
      "Inicia sesión para lanzar y archivar debates estructurados entre modelos.",
    googleBtn: "Continuar con Google",
    emailSectionTitle: "O con una cuenta de correo gratuita:",
    emailPlaceholder: "nombre@ejemplo.com",
    passwordPlaceholder: "Contraseña",
    loginBtn: "Iniciar sesión",
    signupBtn: "Crear cuenta",
    signupDoneMsg: "Cuenta creada. Revisa tu correo si se requiere confirmación.",
    errMissingTopic: "Escribe un tema para debatir.",
    errMissingKeys:
      "Introduce y guarda primero tus claves de Gemini y OpenRouter (consulta la guía si lo necesitas).",
    errSessionExpired: "Sesión caducada, vuelve a iniciar sesión.",
  },
};