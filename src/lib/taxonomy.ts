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
    label: "Philosophie & Ã‰thique",
    subdomains: [
      {
        id: "epistemology-knowledge",
        label: "Ã‰pistÃ©mologie & Connaissance",
        keywords: ["connaissance", "vÃ©ritÃ©", "preuve", "croyance", "science", "savoir", "Ã©pistÃ©mologie"],
      },
      {
        id: "consciousness-mind",
        label: "Conscience & Esprit",
        keywords: ["conscience", "esprit", "qualia", "libre arbitre", "subjectivitÃ©", "mental", "cogito"],
      },
      {
        id: "applied-normative-ethics",
        label: "Ã‰thique appliquÃ©e & Normative",
        keywords: ["Ã©thique", "morale", "justice", "devoir", "droit", "utilitarisme", "dÃ©ontologie", "responsabilitÃ©"],
      },
    ],
  },
  {
    id: "politics-geopolitics-society",
    label: "Politique, GÃ©opolitique & SociÃ©tÃ©",
    subdomains: [
      {
        id: "governance-democracy-institutions",
        label: "Gouvernance, DÃ©mocratie & Institutions",
        keywords: ["dÃ©mocratie", "gouvernance", "institution", "Ã©tat", "loi", "citoyen", "vote", "rÃ©publique"],
      },
      {
        id: "geopolitics-international-order",
        label: "GÃ©opolitique & Ordre international",
        keywords: ["gÃ©opolitique", "souverainetÃ©", "guerre", "paix", "diplomatie", "frontiÃ¨re", "alliance", "puissance"],
      },
      {
        id: "social-dynamics-inequality",
        label: "Dynamiques sociales & InÃ©galitÃ©s",
        keywords: ["sociÃ©tÃ©", "inÃ©galitÃ©", "classe", "Ã©ducation", "santÃ©", "migration", "intÃ©gration", "solidaritÃ©"],
      },
    ],
  },
  {
    id: "exact-sciences-mathematics",
    label: "Sciences exactes & MathÃ©matiques",
    subdomains: [
      {
        id: "foundations-logic-mathematics",
        label: "Fondements, Logique & MathÃ©matiques",
        keywords: ["mathÃ©matique", "logique", "axiome", "thÃ©orÃ¨me", "nombre", "algÃ¨bre", "gÃ©omÃ©trie", "infini"],
      },
      {
        id: "physics-cosmology-matter",
        label: "Physique, Cosmologie & MatiÃ¨re",
        keywords: ["physique", "quantique", "relativitÃ©", "univers", "cosmologie", "Ã©nergie", "particule", "temps"],
      },
      {
        id: "biology-evolution-complex-systems",
        label: "Biologie, Ã‰volution & SystÃ¨mes complexes",
        keywords: ["biologie", "Ã©volution", "gÃ¨ne", "Ã©cologie", "climat", "systÃ¨me", "Ã©mergence", "vivant"],
      },
    ],
  },
  {
    id: "technology-future-of-work",
    label: "Technologie & Futur du travail",
    subdomains: [
      {
        id: "ai-alignment-autonomous-systems",
        label: "IA, Alignement & SystÃ¨mes autonomes",
        keywords: ["intelligence artificielle", "ia", "algorithme", "alignement", "modÃ¨le", "robot", "autonomie"],
      },
      {
        id: "future-of-work-economy",
        label: "Futur du travail & Ã‰conomie",
        keywords: ["travail", "emploi", "Ã©conomie", "productivitÃ©", "marchÃ©", "automatisation", "salaire", "entreprise"],
      },
      {
        id: "digital-sovereignty-privacy",
        label: "SouverainetÃ© numÃ©rique & Vie privÃ©e",
        keywords: ["donnÃ©es", "vie privÃ©e", "cybersÃ©curitÃ©", "plateforme", "surveillance", "numÃ©rique", "cloud"],
      },
    ],
  },
  {
    id: "culture-history-religions",
    label: "Culture, Histoire & Religions",
    subdomains: [
      {
        id: "history-memory-civilizations",
        label: "Histoire, MÃ©moire & Civilisations",
        keywords: ["histoire", "mÃ©moire", "civilisation", "empire", "archive", "hÃ©ritage", "rÃ©volution"],
      },
      {
        id: "religions-sacred-traditions",
        label: "Religions, SacrÃ© & Traditions",
        keywords: ["religion", "foi", "sacrÃ©", "thÃ©ologie", "spiritualitÃ©", "rite", "laÃ¯citÃ©", "mythe"],
      },
      {
        id: "arts-aesthetics-languages",
        label: "Arts, EsthÃ©tique & Langages",
        keywords: ["art", "esthÃ©tique", "beautÃ©", "littÃ©rature", "langue", "langage", "crÃ©ation", "musique"],
      },
    ],
  },
];

export function normalizeDomainId(raw?: string | null): string {
  if (!raw) return "philosophy-ethics";
  const clean = raw.trim().toLowerCase();
  const exact = KNOWLEDGE_TAXONOMY.find((d) => d.id === clean);
  if (exact) return exact.id;
  if (clean.includes("philo") || clean.includes("Ã©thiq") || clean.includes("ethiq")) {
    return "philosophy-ethics";
  }
  if (clean.includes("polit") || clean.includes("gÃ©opol") || clean.includes("geopol") || clean.includes("sociÃ©t") || clean.includes("societ")) {
    return "politics-geopolitics-society";
  }
  if (clean.includes("scienc") || clean.includes("math") || clean.includes("physiq") || clean.includes("biolog")) {
    return "exact-sciences-mathematics";
  }
  if (clean.includes("techno") || clean.includes("travail") || clean.includes("ia") || clean.includes("numÃ©ri") || clean.includes("numeri")) {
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
  return KNOWLEDGE_TAXONOMY.find((d) => d.id === norm)?.label ?? "Philosophie & Ã‰thique";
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