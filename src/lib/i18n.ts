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
    deleteDebateTitle: string;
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
    deleteDebateTitle: "Supprimer ce débat",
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
      "Colle cette clé dans le champ Clé Google AI Studio (Gemini) sur l'écran principal et clique sur Enregistrer les clés.",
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
      "Colle cette clé dans le champ Clé OpenRouter sur l'écran principal et clique sur Enregistrer les clés.",
    guideTipTitle: "Conseil pratique",
    guideTipBody:
      "Les modèles gratuits peuvent parfois connaître des pics de charge ou des limites quotidiennes (429 free-models-per-day) : l'orchestrateur gère les timeouts et bascule automatiquement en cas de saturation.",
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
    deleteDebateTitle: "Delete this debate",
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
      "Paste this key into the Google AI Studio Key (Gemini) field on the main screen and click Save keys.",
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
      "Paste this key into the OpenRouter Key field on the main screen and click Save keys.",
    guideTipTitle: "Practical tip",
    guideTipBody:
      "Free models can experience traffic spikes or daily limits (429 free-models-per-day): the orchestrator handles timeouts and switches engines automatically when needed.",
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
    deleteDebateTitle: "Diese Debatte löschen",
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
      "Füge den Key im Feld Google AI Studio Key (Gemini) auf der Hauptseite ein und klicke auf Keys speichern.",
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
      "Füge den Key im Feld OpenRouter Key auf der Hauptseite ein und klicke auf Keys speichern.",
    guideTipTitle: "Praxistipp",
    guideTipBody:
      "Kostenlose Modelle können Lastspitzen oder Tageslimits (429 free-models-per-day) erreichen: Der Orchestrator verarbeitet Timeouts und wechselt bei Bedarf automatisch den Engine-Pfad.",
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
    deleteDebateTitle: "Eliminar este debate",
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
      "Pega esta clave en el campo Clave Google AI Studio (Gemini) en la pantalla principal y haz clic en Guardar claves.",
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
      "Pega esta clave en el campo Clave OpenRouter en la pantalla principal y haz clic en Guardar claves.",
    guideTipTitle: "Consejo práctico",
    guideTipBody:
      "Los modelos gratuitos pueden sufrir picos de carga o límites diarios (429 free-models-per-day): el orquestador gestiona los timeouts y cambia automáticamente de motor cuando es necesario.",
  },
};