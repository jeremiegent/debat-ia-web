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
    label: "Philosophie & \u00c9thique",
    subdomains: [
      {
        id: "epistemology-knowledge",
        label: "\u00c9pist\u00e9mologie & Connaissance",
        sampleTopics: [
          "Peut-on revendiquer une connaissance objective sans point de vue situ\u00e9 ?",
          "La reproductibilit\u00e9 suffit-elle \u00e0 valider une th\u00e9orie scientifique complexe ?",
        ],
      },
      {
        id: "ethics-bioethics",
        label: "\u00c9thique & Bio\u00e9thique",
        sampleTopics: [
          "Faut-il encadrer strictement l'\u00e9dition g\u00e9n\u00e9tique chez l'embryon humain ?",
          "L'utilitarisme est-il viable face aux droits individuels inali\u00e9nables ?",
        ],
      },
      {
        id: "metaphysics-consciousness",
        label: "M\u00e9taphysique & Conscience",
        sampleTopics: [
          "Un syst\u00e8me artificiel peut-il un jour \u00e9prouver une conscience ph\u00e9nom\u00e9nale ?",
          "Le d\u00e9terminisme physique laisse-t-il une place r\u00e9elle au libre arbitre ?",
        ],
      },
      {
        id: "political-philosophy-justice",
        label: "Philosophie politique & Justice",
        sampleTopics: [
          "L'\u00e9galit\u00e9 des chances exige-t-elle une intervention forte de l'\u00c9tat ?",
          "La d\u00e9sob\u00e9issance civile est-elle l\u00e9gitime dans une d\u00e9mocratie repr\u00e9sentative ?",
        ],
      },
      {
        id: "logic-language",
        label: "Logique & Langage",
        sampleTopics: [
          "Les limites de notre langage bornent-elles vraiment notre pens\u00e9e ?",
          "Le paradoxe de l'intraduisible invalide-t-il l'universalisme des concepts ?",
        ],
      },
    ],
  },
  {
    id: "politics-society",
    label: "Politique, G\u00e9opolitique & Soci\u00e9t\u00e9",
    subdomains: [
      {
        id: "democracy-institutions",
        label: "D\u00e9mocratie & Institutions",
        sampleTopics: [
          "Le tirage au sort citoyen am\u00e9liore-t-il la qualit\u00e9 des d\u00e9cisions publiques ?",
          "La d\u00e9mocratie repr\u00e9sentative est-elle adapt\u00e9e aux d\u00e9cisions \u00e0 long terme ?",
        ],
      },
      {
        id: "economy-social-models",
        label: "\u00c9conomie & Mod\u00e8les sociaux",
        sampleTopics: [
          "Un revenu universel de base renforcerait-il ou affaiblirait-il le travail ?",
          "La croissance du PIB reste-t-elle un indicateur pertinent de progr\u00e8s social ?",
        ],
      },
      {
        id: "geopolitics-international-relations",
        label: "G\u00e9opolitique & Relations internationales",
        sampleTopics: [
          "La multipolarit\u00e9 r\u00e9duit-elle ou augmente-t-elle le risque de conflits majeurs ?",
          "La souverainet\u00e9 technologique prime-t-elle sur le libre-\u00e9change mondial ?",
        ],
      },
      {
        id: "law-civil-liberties",
        label: "Droit & Libert\u00e9s publiques",
        sampleTopics: [
          "O\u00f9 placer la limite entre s\u00e9curit\u00e9 collective et vie priv\u00e9e num\u00e9rique ?",
          "La mod\u00e9ration algorithmique menace-t-elle ou prot\u00e8ge-t-elle la libert\u00e9 d'expression ?",
        ],
      },
      {
        id: "ecological-transition-governance",
        label: "Transition \u00e9cologique & Gouvernance",
        sampleTopics: [
          "La sobri\u00e9t\u00e9 choisie est-elle indispensable malgr\u00e9 les innovations vertes ?",
          "Faut-il instaurer un budget carbone individuel ou sectoriel ?",
        ],
      },
    ],
  },
  {
    id: "exact-sciences",
    label: "Sciences exactes & Math\u00e9matiques",
    subdomains: [
      {
        id: "mathematics-foundations",
        label: "Math\u00e9matiques & Fondements",
        sampleTopics: [
          "Les math\u00e9matiques sont-elles d\u00e9couvertes dans la nature ou invent\u00e9es par l'esprit ?",
          "Les d\u00e9monstrations assist\u00e9es par ordinateur changent-elles la nature de la preuve ?",
        ],
      },
      {
        id: "physics-cosmology",
        label: "Physique & Cosmologie",
        sampleTopics: [
          "L'interpr\u00e9tation d'Everett (mondes multiples) est-elle plus parcimonieuse que Copenhague ?",
          "La recherche d'une th\u00e9orie unifi\u00e9e doit-elle privil\u00e9gier l'\u00e9l\u00e9gance math\u00e9matique ou l'exp\u00e9rience ?",
        ],
      },
      {
        id: "computer-science-algorithms",
        label: "Informatique & Algorithmes",
        sampleTopics: [
          "Les mod\u00e8les fondationnels transforment-ils radicalement le g\u00e9nie logiciel ?",
          "L'opacit\u00e9 des r\u00e9seaux profonds est-elle acceptable dans les syst\u00e8mes critiques ?",
        ],
      },
      {
        id: "biology-evolution",
        label: "Biologie & \u00c9volution",
        sampleTopics: [
          "La synth\u00e8se \u00e9tendue de l'\u00e9volution d\u00e9passe-t-elle le n\u00e9o-darwinisme classique ?",
          "L'\u00e9pig\u00e9n\u00e9tique modifie-t-elle notre compr\u00e9hension de l'h\u00e9r\u00e9dit\u00e9 ?",
        ],
      },
      {
        id: "scientific-method-probabilities",
        label: "M\u00e9thode scientifique & Probabilit\u00e9s",
        sampleTopics: [
          "L'approche bay\u00e9sienne est-elle sup\u00e9rieure aux tests fr\u00e9quentistes en recherche ?",
          "La publication massive de pr\u00e9publications acc\u00e9l\u00e8re-t-elle ou fragilise-t-elle la science ?",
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
          "L'open-source des mod\u00e8les avanc\u00e9s est-il un acc\u00e9l\u00e9rateur de s\u00e9curit\u00e9 ou un risque ?",
          "Peut-on aligner durablement des syst\u00e8mes plus rapides que le contr\u00f4le humain ?",
        ],
      },
      {
        id: "cybersecurity-sovereignty",
        label: "Cybers\u00e9curit\u00e9 & Souverainet\u00e9",
        sampleTopics: [
          "La d\u00e9pendance aux clouds \u00e9trangers constitue-t-elle une vuln\u00e9rabilit\u00e9 critique ?",
          "Le chiffrement de bout en bout doit-il rester absolu face aux enqu\u00eates judiciaires ?",
        ],
      },
      {
        id: "work-education-automation",
        label: "Travail, \u00c9ducation & Automatisation",
        sampleTopics: [
          "Comment r\u00e9former l'\u00e9valuation scolaire \u00e0 l'\u00e8re des assistants IA ?",
          "L'automatisation cognitive va-t-elle r\u00e9duire ou d\u00e9placer les in\u00e9galit\u00e9s salariales ?",
        ],
      },
      {
        id: "energy-infrastructures",
        label: "\u00c9nergie & Infrastructures",
        sampleTopics: [
          "Le nucl\u00e9aire civil est-il indispensable pour s\u00e9curiser une transition bas-carbone ?",
          "Faut-il limiter la consommation \u00e9lectrique des centres de calcul IA ?",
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
          "L'histoire ob\u00e9it-elle \u00e0 des cycles r\u00e9currents ou \u00e0 des ruptures contingentes ?",
          "Peut-on juger les figures historiques avec les crit\u00e8res moraux contemporains ?",
        ],
      },
      {
        id: "religions-secularism-sacred",
        label: "Religions, La\u00efcit\u00e9 & Sacr\u00e9",
        sampleTopics: [
          "Quelle place le fait religieux doit-il occuper dans l'espace public contemporain ?",
          "Le d\u00e9clin des cadres religieux traditionnels laisse-t-il un vide symbolique ?",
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
        label: "Art, Litt\u00e9rature & Esth\u00e9tique",
        sampleTopics: [
          "Une \u0153uvre g\u00e9n\u00e9r\u00e9e avec l'aide d'une IA peut-elle porter une intention artistique ?",
          "La valeur d'une \u0153uvre d\u00e9pend-elle davantage de l'intention de l'auteur ou de la r\u00e9ception ?",
        ],
      },
    ],
  },
];

const LEGACY_DOMAIN_MAP: Record<string, string> = {
  "philosophie & \u00e9thique": "philosophy-ethics",
  "philosophy & ethics": "philosophy-ethics",
  "politique, g\u00e9opolitique & soci\u00e9t\u00e9": "politics-society",
  "politics, geopolitics & society": "politics-society",
  "sciences exactes & math\u00e9matiques": "exact-sciences",
  "exact sciences & mathematics": "exact-sciences",
  "technologie & futur du travail": "tech-work",
  "technology & future of work": "tech-work",
  "culture, histoire & religions": "culture-history-religion",
  "culture, history & religions": "culture-history-religion",
};

const LEGACY_SUBDOMAIN_MAP: Record<string, string> = {
  "\u00e9pist\u00e9mologie & connaissance": "epistemology-knowledge",
  "\u00e9thique & bio\u00e9thique": "ethics-bioethics",
  "m\u00e9taphysique & conscience": "metaphysics-consciousness",
  "philosophie politique & justice": "political-philosophy-justice",
  "logique & langage": "logic-language",
  "d\u00e9mocratie & institutions": "democracy-institutions",
  "\u00e9conomie & mod\u00e8les sociaux": "economy-social-models",
  "g\u00e9opolitique & relations internationales": "geopolitics-international-relations",
  "droit & libert\u00e9s publiques": "law-civil-liberties",
  "transition \u00e9cologique & gouvernance": "ecological-transition-governance",
  "math\u00e9matiques & fondements": "mathematics-foundations",
  "physique & cosmologie": "physics-cosmology",
  "informatique & algorithmes": "computer-science-algorithms",
  "biologie & \u00e9volution": "biology-evolution",
  "m\u00e9thode scientifique & probabilit\u00e9s": "scientific-method-probabilities",
  "ia & alignement": "ai-alignment",
  "cybers\u00e9curit\u00e9 & souverainet\u00e9": "cybersecurity-sovereignty",
  "travail, \u00e9ducation & automatisation": "work-education-automation",
  "\u00e9nergie & infrastructures": "energy-infrastructures",
  "histoire & civilisations": "history-civilizations",
  "religions, la\u00efcit\u00e9 & sacr\u00e9": "religions-secularism-sacred",
  "psychologie & sciences cognitives": "psychology-cognitive-sciences",
  "art, litt\u00e9rature & esth\u00e9tique": "art-literature-aesthetics",
};

export function normalizeDomainId(raw?: string | null): string {
  if (!raw) return KNOWLEDGE_TAXONOMY[0].id;
  const trimmed = raw.trim().toLowerCase();
  const exact = KNOWLEDGE_TAXONOMY.find((d) => d.id.toLowerCase() === trimmed);
  if (exact) return exact.id;
  const mapped = LEGACY_DOMAIN_MAP[trimmed];
  return mapped || KNOWLEDGE_TAXONOMY[0].id;
}

export function normalizeSubdomainId(
  domainId: string,
  raw?: string | null
): string {
  const dom =
    KNOWLEDGE_TAXONOMY.find((d) => d.id === domainId) ?? KNOWLEDGE_TAXONOMY[0];
  if (raw) {
    const trimmed = raw.trim().toLowerCase();
    const exact = dom.subdomains.find((s) => s.id.toLowerCase() === trimmed);
    if (exact) return exact.id;
    const mapped = LEGACY_SUBDOMAIN_MAP[trimmed];
    if (mapped && dom.subdomains.some((s) => s.id === mapped)) return mapped;
    const allSub = KNOWLEDGE_TAXONOMY.flatMap((d) => d.subdomains).find(
      (s) => s.id.toLowerCase() === trimmed || s.label.toLowerCase() === trimmed
    );
    if (allSub) {
      const parentDom = KNOWLEDGE_TAXONOMY.find((d) =>
        d.subdomains.some((sub) => sub.id === allSub.id)
      );
      if (parentDom && parentDom.id === domainId) return allSub.id;
    }
  }
  return dom.subdomains[0].id;
}

export function inferTaxonomyFromTopicHeuristic(topicText: string): {
  domainId: string;
  subdomainId: string;
} {
  const lower = (topicText || "").toLowerCase();

  const rules: Array<{
    keywords: string[];
    domainId: string;
    subdomainId: string;
  }> = [
    {
      keywords: [
        "alignement",
        "alignment",
        "superintelligence",
        "agi",
        "contr\u00f4le humain",
        "open-source",
        "open source",
      ],
      domainId: "tech-work",
      subdomainId: "ai-alignment",
    },
    {
      keywords: [
        "cybers\u00e9curit\u00e9",
        "chiffrement",
        "cloud",
        "souverainet\u00e9 num\u00e9rique",
        "cyber",
      ],
      domainId: "tech-work",
      subdomainId: "cybersecurity-sovereignty",
    },
    {
      keywords: [
        "travail",
        "\u00e9cole",
        "\u00e9ducation",
        "automatisation",
        "emploi",
        "salaire",
      ],
      domainId: "tech-work",
      subdomainId: "work-education-automation",
    },
    {
      keywords: [
        "\u00e9nergie",
        "nucl\u00e9aire",
        "r\u00e9seau \u00e9lectrique",
        "datacenter",
        "centre de calcul",
      ],
      domainId: "tech-work",
      subdomainId: "energy-infrastructures",
    },
    {
      keywords: [
        "math\u00e9matique",
        "th\u00e9or\u00e8me",
        "preuve",
        "axiome",
        "g\u00f6del",
      ],
      domainId: "exact-sciences",
      subdomainId: "mathematics-foundations",
    },
    {
      keywords: [
        "physique",
        "quantique",
        "cosmologie",
        "relativit\u00e9",
        "everett",
        "copenhague",
        "thermodynamique",
      ],
      domainId: "exact-sciences",
      subdomainId: "physics-cosmology",
    },
    {
      keywords: [
        "algorithme",
        "informatique",
        "r\u00e9seau de neurones",
        "logiciel",
        "calculabilit\u00e9",
      ],
      domainId: "exact-sciences",
      subdomainId: "computer-science-algorithms",
    },
    {
      keywords: [
        "biologie",
        "\u00e9volution",
        "\u00e9pig\u00e9n\u00e9tique",
        "g\u00e9n\u00e9tique",
        "darwin",
        "esp\u00e8ce",
      ],
      domainId: "exact-sciences",
      subdomainId: "biology-evolution",
    },
    {
      keywords: [
        "d\u00e9mocratie",
        "tirage au sort",
        "\u00e9lection",
        "institution",
        "citoyen",
      ],
      domainId: "politics-society",
      subdomainId: "democracy-institutions",
    },
    {
      keywords: [
        "\u00e9conomie",
        "pib",
        "revenu universel",
        "march\u00e9",
        "inflation",
        "capitalisme",
      ],
      domainId: "politics-society",
      subdomainId: "economy-social-models",
    },
    {
      keywords: [
        "g\u00e9opolitique",
        "multipolarit\u00e9",
        "souverainet\u00e9",
        "diplomatie",
        "guerre",
        "relations internationales",
      ],
      domainId: "politics-society",
      subdomainId: "geopolitics-international-relations",
    },
    {
      keywords: [
        "droit",
        "libert\u00e9",
        "vie priv\u00e9e",
        "censure",
        "mod\u00e9ration",
        "loi",
      ],
      domainId: "politics-society",
      subdomainId: "law-civil-liberties",
    },
    {
      keywords: [
        "\u00e9cologie",
        "climat",
        "carbone",
        "sobri\u00e9t\u00e9",
        "transition \u00e9cologique",
        "environnement",
      ],
      domainId: "politics-society",
      subdomainId: "ecological-transition-governance",
    },
    {
      keywords: [
        "conscience",
        "libre arbitre",
        "d\u00e9terminisme",
        "m\u00e9taphysique",
        "qualia",
      ],
      domainId: "philosophy-ethics",
      subdomainId: "metaphysics-consciousness",
    },
    {
      keywords: [
        "\u00e9thique",
        "bio\u00e9thique",
        "utilitarisme",
        "morale",
        "embryon",
      ],
      domainId: "philosophy-ethics",
      subdomainId: "ethics-bioethics",
    },
    {
      keywords: [
        "\u00e9pist\u00e9mologie",
        "connaissance",
        "v\u00e9rit\u00e9",
        "objectivit\u00e9",
        "reproductibilit\u00e9",
      ],
      domainId: "philosophy-ethics",
      subdomainId: "epistemology-knowledge",
    },
    {
      keywords: [
        "histoire",
        "civilisation",
        "la\u00efcit\u00e9",
        "religion",
        "psychologie",
        "art",
        "esth\u00e9tique",
        "litt\u00e9rature",
      ],
      domainId: "culture-history-religion",
      subdomainId: "history-civilizations",
    },
  ];

  for (const r of rules) {
    if (r.keywords.some((kw) => lower.includes(kw))) {
      return { domainId: r.domainId, subdomainId: r.subdomainId };
    }
  }

  return {
    domainId: "philosophy-ethics",
    subdomainId: "epistemology-knowledge",
  };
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