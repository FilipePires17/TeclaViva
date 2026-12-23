export interface LessonRecord {
  id: string;
  trackSlug: string;
  title: string;
  description: string;
  orderIndex: number;
  difficulty: number;
  bpm: number;
  payloadJson: Record<string, unknown>;
}

export const INITIAL_LESSONS: LessonRecord[] = [
  // Trilha 1 — Postura e Notas
  {
    id: 't1-do-central',
    trackSlug: 'postura-e-notas',
    title: 'Encontrando o Dó Central',
    description:
      'Localize o Dó 4 usando o grupo de duas teclas pretas e mantenha o punho relaxado.',
    orderIndex: 1,
    difficulty: 1,
    bpm: 60,
    payloadJson: {
      prerequisiteIds: [],
      isBoss: false,
      minAccuracy: 70,
      baseXp: 40,
      hand: 'right',
    },
  },
  {
    id: 't1-do-re-mi',
    trackSlug: 'postura-e-notas',
    title: 'Dó, Ré e Mi (Dedos 1–3)',
    description:
      'Suba e desça entre Dó 4, Ré 4 e Mi 4 mantendo os dedos curvados.',
    orderIndex: 2,
    difficulty: 1,
    bpm: 64,
    payloadJson: {
      prerequisiteIds: ['t1-do-central'],
      isBoss: false,
      minAccuracy: 70,
      baseXp: 45,
      hand: 'right',
    },
  },
  {
    id: 't1-boss-brilha',
    trackSlug: 'postura-e-notas',
    title: 'Chefão: Brilha, Brilha, Estrelinha',
    description:
      'Música de domínio público. Alcance ao menos 80% para desbloquear Mão Direita e Mão Esquerda.',
    orderIndex: 3,
    difficulty: 2,
    bpm: 72,
    payloadJson: {
      prerequisiteIds: ['t1-do-re-mi'],
      isBoss: true,
      minAccuracy: 80,
      baseXp: 120,
      hand: 'right',
    },
  },

  // Trilha 2 — Mão Direita
  {
    id: 't2-cinco-dedos',
    trackSlug: 'mao-direita',
    title: 'Posição de 5 Dedos (Dó–Sol)',
    description:
      'Suba e desça com todos os 5 dedos da mão direita mantendo fluidez.',
    orderIndex: 4,
    difficulty: 2,
    bpm: 68,
    payloadJson: {
      prerequisiteIds: ['t1-boss-brilha'],
      isBoss: false,
      minAccuracy: 70,
      baseXp: 50,
      hand: 'right',
    },
  },
  {
    id: 't2-saltos-melodicos',
    trackSlug: 'mao-direita',
    title: 'Saltos e Notas Repetidas',
    description: 'Pratique terças e quintas com precisão rítmica.',
    orderIndex: 5,
    difficulty: 2,
    bpm: 74,
    payloadJson: {
      prerequisiteIds: ['t2-cinco-dedos'],
      isBoss: false,
      minAccuracy: 70,
      baseXp: 55,
      hand: 'right',
    },
  },
  {
    id: 't2-boss-ode',
    trackSlug: 'mao-direita',
    title: 'Chefão: Ode à Alegria (Beethoven)',
    description:
      'Tema clássico em domínio público com baixos simples. Alcance ao menos 80%.',
    orderIndex: 6,
    difficulty: 3,
    bpm: 80,
    payloadJson: {
      prerequisiteIds: ['t2-saltos-melodicos'],
      isBoss: true,
      minAccuracy: 80,
      baseXp: 140,
      hand: 'both',
    },
  },

  // Trilha 3 — Mão Esquerda
  {
    id: 't3-baixos-do-sol',
    trackSlug: 'mao-esquerda',
    title: 'Baixos em Dó 3 e Sol 3',
    description:
      'Estabilize a mão esquerda alternando a tônica (Dó 3) e a quinta (Sol 3).',
    orderIndex: 7,
    difficulty: 2,
    bpm: 64,
    payloadJson: {
      prerequisiteIds: ['t1-boss-brilha'],
      isBoss: false,
      minAccuracy: 70,
      baseXp: 50,
      hand: 'left',
    },
  },
  {
    id: 't3-cinco-dedos-me',
    trackSlug: 'mao-esquerda',
    title: 'Posição de 5 Dedos (Mão Esquerda)',
    description:
      'Suba e desça de Dó 3 a Sol 3 com os dedos 5 a 1 da mão esquerda.',
    orderIndex: 8,
    difficulty: 2,
    bpm: 66,
    payloadJson: {
      prerequisiteIds: ['t3-baixos-do-sol'],
      isBoss: false,
      minAccuracy: 70,
      baseXp: 55,
      hand: 'left',
    },
  },
  {
    id: 't3-boss-frere',
    trackSlug: 'mao-esquerda',
    title: 'Chefão: Frère Jacques',
    description:
      'Canção tradicional de domínio público liderada pela mão esquerda. Mínimo 80%.',
    orderIndex: 9,
    difficulty: 3,
    bpm: 76,
    payloadJson: {
      prerequisiteIds: ['t3-cinco-dedos-me'],
      isBoss: true,
      minAccuracy: 80,
      baseXp: 140,
      hand: 'both',
    },
  },
];
