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