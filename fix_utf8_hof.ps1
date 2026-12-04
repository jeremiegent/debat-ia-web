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

Write-Host "Correction encodage UTF-8 et traduction Hall of Fame..." -ForegroundColor Cyan

$taxonomyCode = @'
export interface SubdomainNode {
  id: string;
  label: string;
  keywords: string[];
}

export interface DomainNode {
  id: string;
  label: string;
  subdomains: SubdomainNode[];
}

export const KNOWLEDGE_TAXONOMY: DomainNode[] = [
  {
    id: "philosophy-ethics",
    label: "Philosophie & Éthique",
    subdomains: [
      {
        id: "epistemology-knowledge",
        label: "Épistémologie & Connaissance",
        keywords: ["connaissance", "vérité", "preuve", "croyance", "science", "savoir", "épistémologie"],
      },
      {
        id: "consciousness-mind",
        label: "Conscience & Esprit",
        keywords: ["conscience", "esprit", "qualia", "libre arbitre", "subjectivité", "mental", "cogito"],
      },
      {
        id: "applied-normative-ethics",
        label: "Éthique appliquée & Normative",
        keywords: ["éthique", "morale", "justice", "devoir", "droit", "utilitarisme", "déontologie", "responsabilité"],
      },
    ],
  },
  {
    id: "politics-geopolitics-society",
    label: "Politique, Géopolitique & Société",
    subdomains: [
      {
        id: "governance-democracy-institutions",
        label: "Gouvernance, Démocratie & Institutions",
        keywords: ["démocratie", "gouvernance", "institution", "état", "loi", "citoyen", "vote", "république"],
      },
      {
        id: "geopolitics-international-order",
        label: "Géopolitique & Ordre international",
        keywords: ["géopolitique", "souveraineté", "guerre", "paix", "diplomatie", "frontière", "alliance", "puissance"],
      },
      {
        id: "social-dynamics-inequality",
        label: "Dynamiques sociales & Inégalités",
        keywords: ["société", "inégalité", "classe", "éducation", "santé", "migration", "intégration", "solidarité"],
      },
    ],
  },
  {
    id: "exact-sciences-mathematics",
    label: "Sciences exactes & Mathématiques",
    subdomains: [
      {
        id: "foundations-logic-mathematics",
        label: "Fondements, Logique & Mathématiques",
        keywords: ["mathématique", "logique", "axiome", "théorème", "nombre", "algèbre", "géométrie", "infini"],
      },
      {
        id: "physics-cosmology-matter",
        label: "Physique, Cosmologie & Matière",
        keywords: ["physique", "quantique", "relativité", "univers", "cosmologie", "énergie", "particule", "temps"],
      },
      {
        id: "biology-evolution-complex-systems",
        label: "Biologie, Évolution & Systèmes complexes",
        keywords: ["biologie", "évolution", "gène", "écologie", "climat", "système", "émergence", "vivant"],
      },
    ],
  },
  {
    id: "technology-future-of-work",
    label: "Technologie & Futur du travail",
    subdomains: [
      {
        id: "ai-alignment-autonomous-systems",
        label: "IA, Alignement & Systèmes autonomes",
        keywords: ["intelligence artificielle", "ia", "algorithme", "alignement", "modèle", "robot", "autonomie"],
      },
      {
        id: "future-of-work-economy",
        label: "Futur du travail & Économie",
        keywords: ["travail", "emploi", "économie", "productivité", "marché", "automatisation", "salaire", "entreprise"],
      },
      {
        id: "digital-sovereignty-privacy",
        label: "Souveraineté numérique & Vie privée",
        keywords: ["données", "vie privée", "cybersécurité", "plateforme", "surveillance", "numérique", "cloud"],
      },
    ],
  },
  {
    id: "culture-history-religions",
    label: "Culture, Histoire & Religions",
    subdomains: [
      {
        id: "history-memory-civilizations",
        label: "Histoire, Mémoire & Civilisations",
        keywords: ["histoire", "mémoire", "civilisation", "empire", "archive", "héritage", "révolution"],
      },
      {
        id: "religions-sacred-traditions",
        label: "Religions, Sacré & Traditions",
        keywords: ["religion", "foi", "sacré", "théologie", "spiritualité", "rite", "laïcité", "mythe"],
      },
      {
        id: "arts-aesthetics-languages",
        label: "Arts, Esthétique & Langages",
        keywords: ["art", "esthétique", "beauté", "littérature", "langue", "langage", "création", "musique"],
      },
    ],
  },
];

export function normalizeDomainId(raw?: string | null): string {
  if (!raw) return "philosophy-ethics";
  const clean = raw.trim().toLowerCase();
  const exact = KNOWLEDGE_TAXONOMY.find((d) => d.id === clean);
  if (exact) return exact.id;
  if (clean.includes("philo") || clean.includes("éthiq") || clean.includes("ethiq")) {
    return "philosophy-ethics";
  }
  if (clean.includes("polit") || clean.includes("géopol") || clean.includes("geopol") || clean.includes("sociét") || clean.includes("societ")) {
    return "politics-geopolitics-society";
  }
  if (clean.includes("scienc") || clean.includes("math") || clean.includes("physiq") || clean.includes("biolog")) {
    return "exact-sciences-mathematics";
  }
  if (clean.includes("techno") || clean.includes("travail") || clean.includes("ia") || clean.includes("numéri") || clean.includes("numeri")) {
    return "technology-future-of-work";
  }
  if (clean.includes("cultur") || clean.includes("histoir") || clean.includes("relig") || clean.includes("art")) {
    return "culture-history-religions";
  }
  return "philosophy-ethics";
}

export function normalizeSubdomainId(domainId: string, raw?: string | null): string {
  const dom = KNOWLEDGE_TAXONOMY.find((d) => d.id === domainId) ?? KNOWLEDGE_TAXONOMY[0];
  if (!raw) return dom.subdomains[0].id;
  const clean = raw.trim().toLowerCase();
  const exact = dom.subdomains.find((s) => s.id === clean);
  if (exact) return exact.id;
  const byLabel = dom.subdomains.find(
    (s) => s.label.toLowerCase().includes(clean) || clean.includes(s.label.toLowerCase())
  );
  if (byLabel) return byLabel.id;
  return dom.subdomains[0].id;
}

export function getDomainLabel(domainId?: string | null): string {
  const norm = normalizeDomainId(domainId);
  return KNOWLEDGE_TAXONOMY.find((d) => d.id === norm)?.label ?? "Philosophie & Éthique";
}

export function getSubdomainLabel(domainId?: string | null, subdomainId?: string | null): string {
  const normDom = normalizeDomainId(domainId);
  const dom = KNOWLEDGE_TAXONOMY.find((d) => d.id === normDom) ?? KNOWLEDGE_TAXONOMY[0];
  const normSub = normalizeSubdomainId(normDom, subdomainId);
  return dom.subdomains.find((s) => s.id === normSub)?.label ?? dom.subdomains[0].label;
}

export function inferTaxonomyFromTopicHeuristic(topic: string): {
  domainId: string;
  subdomainId: string;
} {
  const lower = (topic || "").toLowerCase();
  let bestDomain = KNOWLEDGE_TAXONOMY[0];
  let bestSubdomain = bestDomain.subdomains[0];
  let bestScore = -1;

  for (const dom of KNOWLEDGE_TAXONOMY) {
    for (const sub of dom.subdomains) {
      let score = 0;
      for (const kw of sub.keywords) {
        if (lower.includes(kw)) {
          score += kw.length > 5 ? 2 : 1;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestDomain = dom;
        bestSubdomain = sub;
      }
    }
  }

  return {
    domainId: bestDomain.id,
    subdomainId: bestSubdomain.id,
  };
}
'@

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
  },
};
'@

$hallOfFameCode = @'
"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
import { UI_TEXT, type UiLang } from "@/lib/i18n";
import { KNOWLEDGE_TAXONOMY } from "@/lib/taxonomy";
import { ArenaBackdrop } from "@/components/ArenaBackdrop";

interface EvaluationRow {
  id: string;
  domain_id: string;
  subdomain_id: string;
  mode: string;
  orchestrator_model: string | null;
  participant_model: string;
  persuasion_score: number;
  is_winner: boolean;
  created_at: string;
}

interface ModelRankingItem {
  model: string;
  avgScore: number;
  evaluationsCount: number;
  winsCount: number;
  winRate: number;
}

const HOF_LABELS: Record<
  UiLang,
  {
    backArena: string;
    title: string;
    subtitle: string;
    domainLabel: string;
    allDomains: string;
    subdomainLabel: string;
    allSubdomains: string;
    loadingText: string;
    emptyText: string;
    avgScoreLabel: string;
    evalsLabel: string;
    winsLabel: string;
    winRateLabel: string;
    colRank: string;
    colModel: string;
    colAvgScore: string;
    colWinRate: string;
    colEvals: string;
  }
> = {
  fr: {
    backArena: "Retour à l'arène",
    title: "Hall of Fame — Force de persuasion par domaine",
    subtitle:
      "Classement des modèles d'IA évalués uniquement sur leur force argumentative et de persuasion, indépendamment de leurs opinions.",
    domainLabel: "Domaine",
    allDomains: "Tous les domaines",
    subdomainLabel: "Sous-domaine",
    allSubdomains: "Tous les sous-domaines",
    loadingText: "Chargement du classement...",
    emptyText:
      "Aucune évaluation enregistrée pour ce filtre. Lancez un débat ou un duel sur l'arène pour alimenter le Hall of Fame.",
    avgScoreLabel: "Score moyen",
    evalsLabel: "Évaluations",
    winsLabel: "Victoires",
    winRateLabel: "Taux de victoire",
    colRank: "Rang",
    colModel: "Modèle IA",
    colAvgScore: "Score moyen",
    colWinRate: "Taux de victoire",
    colEvals: "Évaluations",
  },
  en: {
    backArena: "Back to arena",
    title: "Hall of Fame — Persuasion strength by domain",
    subtitle:
      "Ranking of AI models evaluated strictly on argumentative and persuasive strength, regardless of their stances.",
    domainLabel: "Domain",
    allDomains: "All domains",
    subdomainLabel: "Subdomain",
    allSubdomains: "All subdomains",
    loadingText: "Loading leaderboard...",
    emptyText:
      "No evaluations recorded for this filter yet. Launch a debate or duel in the arena to populate the Hall of Fame.",
    avgScoreLabel: "Average score",
    evalsLabel: "Evaluations",
    winsLabel: "Wins",
    winRateLabel: "Win rate",
    colRank: "Rank",
    colModel: "AI Model",
    colAvgScore: "Avg score",
    colWinRate: "Win rate",
    colEvals: "Evaluations",
  },
  de: {
    backArena: "Zurück zur Arena",
    title: "Hall of Fame — Überzeugungskraft nach Bereich",
    subtitle:
      "Rangliste der KI-Modelle, bewertet allein nach argumentativer Stärke und Überzeugungskraft, unabhängig von Standpunkten.",
    domainLabel: "Bereich",
    allDomains: "Alle Bereiche",
    subdomainLabel: "Teilbereich",
    allSubdomains: "Alle Teilbereiche",
    loadingText: "Lade Rangliste...",
    emptyText:
      "Für diesen Filter liegen noch keine Bewertungen vor. Starten Sie eine Debatte oder ein Duell in der Arena.",
    avgScoreLabel: "Durchschnitt",
    evalsLabel: "Bewertungen",
    winsLabel: "Siege",
    winRateLabel: "Siegquote",
    colRank: "Platz",
    colModel: "KI-Modell",
    colAvgScore: "Schnitt",
    colWinRate: "Siegquote",
    colEvals: "Bewertungen",
  },
  es: {
    backArena: "Volver a la arena",
    title: "Hall of Fame — Fuerza de persuasión por dominio",
    subtitle:
      "Clasificación de modelos de IA evaluados únicamente por su fuerza argumentativa y de persuasión, sin importar sus posturas.",
    domainLabel: "Dominio",
    allDomains: "Todos los dominios",
    subdomainLabel: "Subdominio",
    allSubdomains: "Todos los subdominios",
    loadingText: "Cargando clasificación...",
    emptyText:
      "Aún no hay evaluaciones para este filtro. Lanza un debate o un duelo en la arena para llenar el Hall of Fame.",
    avgScoreLabel: "Puntuación media",
    evalsLabel: "Evaluaciones",
    winsLabel: "Victorias",
    winRateLabel: "Tasa de victoria",
    colRank: "Puesto",
    colModel: "Modelo IA",
    colAvgScore: "Media",
    colWinRate: "Victorias",
    colEvals: "Evaluaciones",
  },
};

export default function HallOfFamePage() {
  const [supabase] = useState(() => createClient());
  const [uiLang, setUiLang] = useState<UiLang>("fr");
  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [rows, setRows] = useState<EvaluationRow[]>([]);
  const [loading, setLoading] = useState<boolean>(true);

  useEffect(() => {
    const savedLang = localStorage.getItem("debat_ui_lang") as UiLang | null;
    if (savedLang && savedLang in UI_TEXT) {
      setUiLang(savedLang);
    }
  }, []);

  const h = HOF_LABELS[uiLang];

  const loadEvaluations = useCallback(async () => {
    setLoading(true);
    try {
      let query = supabase
        .from("debate_evaluations")
        .select(
          "id, domain_id, subdomain_id, mode, orchestrator_model, participant_model, persuasion_score, is_winner, created_at"
        )
        .order("created_at", { ascending: false })
        .limit(500);

      if (selectedDomain !== "all") {
        query = query.eq("domain_id", selectedDomain);
      }
      if (selectedSubdomain !== "all") {
        query = query.eq("subdomain_id", selectedSubdomain);
      }

      const { data } = await query;
      setRows((data as EvaluationRow[]) ?? []);
    } finally {
      setLoading(false);
    }
  }, [supabase, selectedDomain, selectedSubdomain]);

  useEffect(() => {
    loadEvaluations();
  }, [loadEvaluations]);

  const currentDomainObj = KNOWLEDGE_TAXONOMY.find(
    (d) => d.id === selectedDomain
  );

  const rankings: ModelRankingItem[] = (() => {
    const map = new Map<
      string,
      { totalScore: number; count: number; wins: number }
    >();

    for (const r of rows) {
      const key = r.participant_model || "unknown";
      const prev = map.get(key) ?? { totalScore: 0, count: 0, wins: 0 };
      prev.totalScore += Number(r.persuasion_score) || 0;
      prev.count += 1;
      if (r.is_winner) prev.wins += 1;
      map.set(key, prev);
    }

    return Array.from(map.entries())
      .map(([model, stats]) => ({
        model,
        avgScore: stats.count > 0 ? stats.totalScore / stats.count : 0,
        evaluationsCount: stats.count,
        winsCount: stats.wins,
        winRate: stats.count > 0 ? (stats.wins / stats.count) * 100 : 0,
      }))
      .sort((a, b) => {
        if (b.avgScore !== a.avgScore) return b.avgScore - a.avgScore;
        return b.winRate - a.winRate;
      });
  })();

  const topThree = rankings.slice(0, 3);

  return (
    <main className="relative min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <ArenaBackdrop />
      <div className="relative z-10 max-w-5xl mx-auto space-y-6">
        <header className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-4">
          <Link
            href="/"
            className="text-sm text-indigo-400 hover:text-indigo-300 underline"
          >
            &larr; {h.backArena}
          </Link>
          <div className="flex items-center gap-2">
            <label htmlFor="hofLangSelect" className="text-xs text-slate-400">
              {UI_TEXT[uiLang].uiLangLabel}
            </label>
            <select
              id="hofLangSelect"
              value={uiLang}
              onChange={(e) => {
                const next = e.target.value as UiLang;
                setUiLang(next);
                localStorage.setItem("debat_ui_lang", next);
              }}
              className="rounded-lg bg-slate-900/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
            >
              <option value="fr">Français</option>
              <option value="en">English</option>
              <option value="de">Deutsch</option>
              <option value="es">Español</option>
            </select>
          </div>
        </header>

        <section className="rounded-xl border border-amber-700/40 bg-slate-900/90 backdrop-blur-sm p-6 space-y-2">
          <h1 className="text-2xl font-semibold text-amber-300">{h.title}</h1>
          <p className="text-sm text-slate-300">{h.subtitle}</p>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm p-5 grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label
              htmlFor="hofDomainSelect"
              className="block text-xs text-slate-400 mb-1"
            >
              {h.domainLabel}
            </label>
            <select
              id="hofDomainSelect"
              value={selectedDomain}
              onChange={(e) => {
                setSelectedDomain(e.target.value);
                setSelectedSubdomain("all");
              }}
              className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-3 py-2 text-xs text-slate-100"
            >
              <option value="all">{h.allDomains}</option>
              {KNOWLEDGE_TAXONOMY.map((dom) => (
                <option key={dom.id} value={dom.id}>
                  {dom.label}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="hofSubdomainSelect"
              className="block text-xs text-slate-400 mb-1"
            >
              {h.subdomainLabel}
            </label>
            <select
              id="hofSubdomainSelect"
              value={selectedSubdomain}
              onChange={(e) => setSelectedSubdomain(e.target.value)}
              className="w-full rounded-lg bg-slate-950/90 border border-slate-700 px-3 py-2 text-xs text-slate-100"
            >
              <option value="all">{h.allSubdomains}</option>
              {(currentDomainObj?.subdomains ?? []).map((sub) => (
                <option key={sub.id} value={sub.id}>
                  {sub.label}
                </option>
              ))}
            </select>
          </div>
        </section>

        {loading ? (
          <div className="rounded-xl border border-slate-800 bg-slate-900/90 p-6 text-sm text-slate-400">
            {h.loadingText}
          </div>
        ) : rankings.length === 0 ? (
          <div className="rounded-xl border border-slate-800 bg-slate-900/90 p-6 text-sm text-slate-400">
            {h.emptyText}
          </div>
        ) : (
          <>
            <section className="grid grid-cols-1 md:grid-cols-3 gap-4">
              {topThree.map((item, idx) => (
                <div
                  key={item.model}
                  className={`rounded-xl border p-5 space-y-2 backdrop-blur-sm ${
                    idx === 0
                      ? "border-amber-500/70 bg-amber-950/25"
                      : idx === 1
                        ? "border-slate-500/60 bg-slate-900/90"
                        : "border-orange-700/60 bg-slate-900/90"
                  }`}
                >
                  <div className="flex items-center justify-between text-xs">
                    <span className="font-semibold text-amber-300">
                      #{idx + 1}
                    </span>
                    <span className="text-slate-300">
                      {h.avgScoreLabel}:{" "}
                      <strong className="text-emerald-400">
                        {item.avgScore.toFixed(1)} / 100
                      </strong>
                    </span>
                  </div>
                  <p className="text-sm font-mono text-slate-100 break-all">
                    {item.model}
                  </p>
                  <div className="flex items-center justify-between text-xs text-slate-400 pt-1">
                    <span>
                      {h.winsLabel}: {item.winsCount} ({item.winRate.toFixed(0)}%)
                    </span>
                    <span>
                      {item.evaluationsCount} {h.evalsLabel.toLowerCase()}
                    </span>
                  </div>
                </div>
              ))}
            </section>

            <section className="rounded-xl border border-slate-800 bg-slate-900/90 backdrop-blur-sm overflow-hidden">
              <div className="overflow-x-auto">
                <table className="w-full text-left text-xs">
                  <thead className="border-b border-slate-800 bg-slate-950/80 text-slate-400 uppercase">
                    <tr>
                      <th className="py-3 px-4">{h.colRank}</th>
                      <th className="py-3 px-4">{h.colModel}</th>
                      <th className="py-3 px-4">{h.colAvgScore}</th>
                      <th className="py-3 px-4">{h.colWinRate}</th>
                      <th className="py-3 px-4">{h.colEvals}</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-800/70">
                    {rankings.map((item, idx) => (
                      <tr key={item.model} className="hover:bg-slate-800/40">
                        <td className="py-3 px-4 font-semibold text-amber-300">
                          #{idx + 1}
                        </td>
                        <td className="py-3 px-4 font-mono text-slate-100 break-all">
                          {item.model}
                        </td>
                        <td className="py-3 px-4 font-semibold text-emerald-400">
                          {item.avgScore.toFixed(2)} / 100
                        </td>
                        <td className="py-3 px-4 text-slate-300">
                          {item.winsCount} ({item.winRate.toFixed(1)}%)
                        </td>
                        <td className="py-3 px-4 text-slate-400">
                          {item.evaluationsCount}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        )}
      </div>
    </main>
  );
}
'@

Write-Utf8NoBom -RelPath "src\lib\taxonomy.ts" -Content $taxonomyCode
Write-Utf8NoBom -RelPath "src\lib\i18n.ts" -Content $i18nCode
Write-Utf8NoBom -RelPath "src\app\hall-of-fame\page.tsx" -Content $hallOfFameCode

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}