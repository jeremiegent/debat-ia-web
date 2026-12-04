export interface SubdomainDefinition {
  id: string;
  label: string;
  sampleTopics: string[];
}

export interface DomainDefinition {
  id: string;
  label: string;
  subdomains: SubdomainDefinition[];
}

export const KNOWLEDGE_TAXONOMY: DomainDefinition[] = [
  {
    id: "philosophy-ethics",
    label: "Philosophie & Ã‰thique",
    subdomains: [
      {
        id: "epistemology-knowledge",
        label: "Ã‰pistÃ©mologie & Connaissance",
        sampleTopics: [
          "Peut-on revendiquer une connaissance objective sans point de vue situÃ© ?",
          "La reproductibilitÃ© suffit-elle Ã  valider une thÃ©orie scientifique complexe ?",
        ],
      },
      {
        id: "ethics-bioethics",
        label: "Ã‰thique & BioÃ©thique",
        sampleTopics: [
          "Faut-il encadrer strictement l'Ã©dition gÃ©nÃ©tique chez l'embryon humain ?",
          "L'utilitarisme est-il viable face aux droits individuels inaliÃ©nables ?",
        ],
      },
      {
        id: "metaphysics-consciousness",
        label: "MÃ©taphysique & Conscience",
        sampleTopics: [
          "Un systÃ¨me artificiel peut-il un jour Ã©prouver une conscience phÃ©nomÃ©nale ?",
          "Le dÃ©terminisme physique laisse-t-il une place rÃ©elle au libre arbitre ?",
        ],
      },
      {
        id: "political-philosophy-justice",
        label: "Philosophie politique & Justice",
        sampleTopics: [
          "L'Ã©galitÃ© des chances exige-t-elle une intervention forte de l'Ã‰tat ?",
          "La dÃ©sobÃ©issance civile est-elle lÃ©gitime dans une dÃ©mocratie reprÃ©sentative ?",
        ],
      },
      {
        id: "logic-language",
        label: "Logique & Langage",
        sampleTopics: [
          "Les limites de notre langage bornent-elles vraiment notre pensÃ©e ?",
          "Le paradoxe de l'intraduisible invalide-t-il l'universalisme des concepts ?",
        ],
      },
    ],
  },
  {
    id: "politics-society",
    label: "Politique, GÃ©opolitique & SociÃ©tÃ©",
    subdomains: [
      {
        id: "democracy-institutions",
        label: "DÃ©mocratie & Institutions",
        sampleTopics: [
          "Le tirage au sort citoyen amÃ©liore-t-il la qualitÃ© des dÃ©cisions publiques ?",
          "La dÃ©mocratie reprÃ©sentative est-elle adaptÃ©e aux dÃ©cisions Ã  long terme ?",
        ],
      },
      {
        id: "economy-social-models",
        label: "Ã‰conomie & ModÃ¨les sociaux",
        sampleTopics: [
          "Un revenu universel de base renforcerait-il ou affaiblirait-il le travail ?",
          "La croissance du PIB reste-t-elle un indicateur pertinent de progrÃ¨s social ?",
        ],
      },
      {
        id: "geopolitics-international-relations",
        label: "GÃ©opolitique & Relations internationales",
        sampleTopics: [
          "La multipolaritÃ© rÃ©duit-elle ou augmente-t-elle le risque de conflits majeurs ?",
          "La souverainetÃ© technologique prime-t-elle sur le libre-Ã©change mondial ?",
        ],
      },
      {
        id: "law-civil-liberties",
        label: "Droit & LibertÃ©s publiques",
        sampleTopics: [
          "OÃ¹ placer la limite entre sÃ©curitÃ© collective et vie privÃ©e numÃ©rique ?",
          "La modÃ©ration algorithmique menace-t-elle ou protÃ¨ge-t-elle la libertÃ© d'expression ?",
        ],
      },
      {
        id: "ecological-transition-governance",
        label: "Transition Ã©cologique & Gouvernance",
        sampleTopics: [
          "La sobriÃ©tÃ© choisie est-elle indispensable malgrÃ© les innovations vertes ?",
          "Faut-il instaurer un budget carbone individuel ou sectoriel ?",
        ],
      },
    ],
  },
  {
    id: "exact-sciences",
    label: "Sciences exactes & MathÃ©matiques",
    subdomains: [
      {
        id: "mathematics-foundations",
        label: "MathÃ©matiques & Fondements",
        sampleTopics: [
          "Les mathÃ©matiques sont-elles dÃ©couvertes dans la nature ou inventÃ©es par l'esprit ?",
          "Les dÃ©monstrations assistÃ©es par ordinateur changent-elles la nature de la preuve ?",
        ],
      },
      {
        id: "physics-cosmology",
        label: "Physique & Cosmologie",
        sampleTopics: [
          "L'interprÃ©tation d'Everett (mondes multiples) est-elle plus parcimonieuse que Copenhague ?",
          "La recherche d'une thÃ©orie unifiÃ©e doit-elle privilÃ©gier l'Ã©lÃ©gance mathÃ©matique ou l'expÃ©rience ?",
        ],
      },
      {
        id: "computer-science-algorithms",
        label: "Informatique & Algorithmes",
        sampleTopics: [
          "Les modÃ¨les fondationnels transforment-ils radicalement le gÃ©nie logiciel ?",
          "L'opacitÃ© des rÃ©seaux profonds est-elle acceptable dans les systÃ¨mes critiques ?",
        ],
      },
      {
        id: "biology-evolution",
        label: "Biologie & Ã‰volution",
        sampleTopics: [
          "La synthÃ¨se Ã©tendue de l'Ã©volution dÃ©passe-t-elle le nÃ©o-darwinisme classique ?",
          "L'Ã©pigÃ©nÃ©tique modifie-t-elle notre comprÃ©hension de l'hÃ©rÃ©ditÃ© ?",
        ],
      },
      {
        id: "scientific-method-probabilities",
        label: "MÃ©thode scientifique & ProbabilitÃ©s",
        sampleTopics: [
          "L'approche bayÃ©sienne est-elle supÃ©rieure aux tests frÃ©quentistes en recherche ?",
          "La publication massive de prÃ©publications accÃ©lÃ¨re-t-elle ou fragilise-t-elle la science ?",
        ],
      },
    ],
  },
  {
    id: "tech-work",
    label: "Technologie & Futur du travail",
    subdomains: [
      {
        id: "ai-alignment",
        label: "IA & Alignement",
        sampleTopics: [
          "L'open-source des modÃ¨les avancÃ©s est-il un accÃ©lÃ©rateur de sÃ©curitÃ© ou un risque ?",
          "Peut-on aligner durablement des systÃ¨mes plus rapides que le contrÃ´le humain ?",
        ],
      },
      {
        id: "cybersecurity-sovereignty",
        label: "CybersÃ©curitÃ© & SouverainetÃ©",
        sampleTopics: [
          "La dÃ©pendance aux clouds Ã©trangers constitue-t-elle une vulnÃ©rabilitÃ© critique ?",
          "Le chiffrement de bout en bout doit-il rester absolu face aux enquÃªtes judiciaires ?",
        ],
      },
      {
        id: "work-education-automation",
        label: "Travail, Ã‰ducation & Automatisation",
        sampleTopics: [
          "Comment rÃ©former l'Ã©valuation scolaire Ã  l'Ã¨re des assistants IA ?",
          "L'automatisation cognitive va-t-elle rÃ©duire ou dÃ©placer les inÃ©galitÃ©s salariales ?",
        ],
      },
      {
        id: "energy-infrastructures",
        label: "Ã‰nergie & Infrastructures",
        sampleTopics: [
          "Le nuclÃ©aire civil est-il indispensable pour sÃ©curiser une transition bas-carbone ?",
          "Faut-il limiter la consommation Ã©lectrique des centres de calcul IA ?",
        ],
      },
    ],
  },
  {
    id: "culture-history-religion",
    label: "Culture, Histoire & Religions",
    subdomains: [
      {
        id: "history-civilizations",
        label: "Histoire & Civilisations",
        sampleTopics: [
          "L'histoire obÃ©it-elle Ã  des cycles rÃ©currents ou Ã  des ruptures contingentes ?",
          "Peut-on juger les figures historiques avec les critÃ¨res moraux contemporains ?",
        ],
      },
      {
        id: "religions-secularism-sacred",
        label: "Religions, LaÃ¯citÃ© & SacrÃ©",
        sampleTopics: [
          "Quelle place le fait religieux doit-il occuper dans l'espace public contemporain ?",
          "Le dÃ©clin des cadres religieux traditionnels laisse-t-il un vide symbolique ?",
        ],
      },
      {
        id: "psychology-cognitive-sciences",
        label: "Psychologie & Sciences cognitives",
        sampleTopics: [
          "Nos biais cognitifs sont-ils avant tout des heuristiques adaptatives ?",
          "L'attention humaine est-elle devenue une ressource rare sous pression constante ?",
        ],
      },
      {
        id: "art-literature-aesthetics",
        label: "Art, LittÃ©rature & EsthÃ©tique",
        sampleTopics: [
          "Une Å“uvre gÃ©nÃ©rÃ©e avec l'aide d'une IA peut-elle porter une intention artistique ?",
          "La valeur d'une Å“uvre dÃ©pend-elle davantage de l'intention de l'auteur ou de la rÃ©ception ?",
        ],
      },
    ],
  },
];

const LEGACY_DOMAIN_MAP: Record<string, string> = {
  "philosophie & Ã©thique": "philosophy-ethics",
  "philosophy & ethics": "philosophy-ethics",
  "politique, gÃ©opolitique & sociÃ©tÃ©": "politics-society",
  "politics, geopolitics & society": "politics-society",
  "sciences exactes & mathÃ©matiques": "exact-sciences",
  "exact sciences & mathematics": "exact-sciences",
  "technologie & futur du travail": "tech-work",
  "technology & future of work": "tech-work",
  "culture, histoire & religions": "culture-history-religion",
  "culture, history & religions": "culture-history-religion",
};

const LEGACY_SUBDOMAIN_MAP: Record<string, string> = {
  "Ã©pistÃ©mologie & connaissance": "epistemology-knowledge",
  "Ã©thique & bioÃ©thique": "ethics-bioethics",
  "mÃ©taphysique & conscience": "metaphysics-consciousness",
  "philosophie politique & justice": "political-philosophy-justice",
  "logique & langage": "logic-language",
  "dÃ©mocratie & institutions": "democracy-institutions",
  "Ã©conomie & modÃ¨les sociaux": "economy-social-models",
  "gÃ©opolitique & relations internationales": "geopolitics-international-relations",
  "droit & libertÃ©s publiques": "law-civil-liberties",
  "transition Ã©cologique & gouvernance": "ecological-transition-governance",
  "mathÃ©matiques & fondements": "mathematics-foundations",
  "physique & cosmologie": "physics-cosmology",
  "informatique & algorithmes": "computer-science-algorithms",
  "biologie & Ã©volution": "biology-evolution",
  "mÃ©thode scientifique & probabilitÃ©s": "scientific-method-probabilities",
  "ia & alignement": "ai-alignment",
  "cybersÃ©curitÃ© & souverainetÃ©": "cybersecurity-sovereignty",
  "travail, Ã©ducation & automatisation": "work-education-automation",
  "Ã©nergie & infrastructures": "energy-infrastructures",
  "histoire & civilisations": "history-civilizations",
  "religions, laÃ¯citÃ© & sacrÃ©": "religions-secularism-sacred",
  "psychologie & sciences cognitives": "psychology-cognitive-sciences",
  "art, littÃ©rature & esthÃ©tique": "art-literature-aesthetics",
};

export function normalizeDomainId(raw?: string | null): string {
  if (!raw) return KNOWLEDGE_TAXONOMY[0].id;
  const trimmed = raw.trim();
  if (KNOWLEDGE_TAXONOMY.some((d) => d.id === trimmed)) return trimmed;
  const mapped = LEGACY_DOMAIN_MAP[trimmed.toLowerCase()];
  return mapped || KNOWLEDGE_TAXONOMY[0].id;
}

export function normalizeSubdomainId(
  domainId: string,
  raw?: string | null
): string {
  const dom =
    KNOWLEDGE_TAXONOMY.find((d) => d.id === domainId) ?? KNOWLEDGE_TAXONOMY[0];
  if (raw) {
    const trimmed = raw.trim();
    if (dom.subdomains.some((s) => s.id === trimmed)) return trimmed;
    const mapped = LEGACY_SUBDOMAIN_MAP[trimmed.toLowerCase()];
    if (mapped && dom.subdomains.some((s) => s.id === mapped)) return mapped;
  }
  return dom.subdomains[0].id;
}

export function getDomainLabel(domainId?: string | null): string {
  const id = normalizeDomainId(domainId);
  return (
    KNOWLEDGE_TAXONOMY.find((d) => d.id === id)?.label ??
    KNOWLEDGE_TAXONOMY[0].label
  );
}

export function getSubdomainLabel(
  domainId?: string | null,
  subdomainId?: string | null
): string {
  const dId = normalizeDomainId(domainId);
  const dom =
    KNOWLEDGE_TAXONOMY.find((d) => d.id === dId) ?? KNOWLEDGE_TAXONOMY[0];
  const sId = normalizeSubdomainId(dId, subdomainId);
  return (
    dom.subdomains.find((s) => s.id === sId)?.label ?? dom.subdomains[0].label
  );
}

export interface SurpriseConfig {
  domainId: string;
  subdomainId: string;
  topic: string;
  mode: "debate" | "dialogue";
  participantCount: number;
  dialogueTurns: number;
  orchestratorSelectionMode: "auto" | "manual";
  orchestratorModel: string;
  modelSelectionMode: "auto" | "manual";
  selectedModels: string[];
}

function pickRandom<T>(arr: T[]): T {
  return arr[Math.floor(Math.random() * arr.length)];
}

export function buildSurpriseConfig(
  geminiModels: string[],
  openrouterModels: string[]
): SurpriseConfig {
  const domainObj = pickRandom(KNOWLEDGE_TAXONOMY);
  const subdomainObj = pickRandom(domainObj.subdomains);
  const topicPool =
    subdomainObj.sampleTopics.length > 0
      ? subdomainObj.sampleTopics
      : [`Quels sont les enjeux majeurs de "${subdomainObj.label}" aujourd'hui ?`];
  const topic = pickRandom(topicPool);

  const mode: "debate" | "dialogue" = Math.random() < 0.5 ? "dialogue" : "debate";
  const participantCount = mode === "dialogue" ? 2 : pickRandom([2, 3, 4]);
  const dialogueTurns = pickRandom([2, 3]);

  const orchCandidates = [
    ...geminiModels.map((m) => `google:${m}`),
    ...openrouterModels.map((m) => `openrouter:${m}`),
  ];

  const useManualOrch = orchCandidates.length > 0 && Math.random() < 0.65;
  const orchestratorModel = useManualOrch ? pickRandom(orchCandidates) : "";

  const shuffledParticipants = [...openrouterModels].sort(
    () => Math.random() - 0.5
  );
  const useManualParticipants =
    shuffledParticipants.length >= participantCount && Math.random() < 0.7;

  const selectedModels = useManualParticipants
    ? Array.from(
        { length: 5 },
        (_, idx) => shuffledParticipants[idx % shuffledParticipants.length]
      )
    : [];

  return {
    domainId: domainObj.id,
    subdomainId: subdomainObj.id,
    topic,
    mode,
    participantCount,
    dialogueTurns,
    orchestratorSelectionMode: useManualOrch ? "manual" : "auto",
    orchestratorModel,
    modelSelectionMode: useManualParticipants ? "manual" : "auto",
    selectedModels,
  };
}