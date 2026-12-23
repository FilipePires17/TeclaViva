import '../../practice/models/exercise_models.dart';
import '../models/gamification_models.dart';

const List<SkillNode> kInitialSkillTree = [
  // ── Trilha 1: Postura e Notas ──────────────────────────────────────────────
  SkillNode(
    id: 't1-do-central',
    track: TrackId.postureAndNotes,
    title: 'Encontrando o Dó Central',
    description:
        'Localize o Dó 4 usando o grupo de duas teclas pretas e mantenha o punho relaxado.',
    prerequisiteIds: [],
    baseXp: 40,
    exercise: PracticeExercise(
      id: 't1-do-central',
      title: 'Encontrando o Dó Central',
      subtitle: 'Mão direita • dedo 1 • pulso constante',
      bpm: 60,
      notes: [
        ExerciseNote(id: 1, midiNote: 60, startBeat: 0, durationBeats: 2, hand: Hand.right, finger: 1),
        ExerciseNote(id: 2, midiNote: 60, startBeat: 2, durationBeats: 2, hand: Hand.right, finger: 1),
        ExerciseNote(id: 3, midiNote: 60, startBeat: 4, durationBeats: 2, hand: Hand.right, finger: 1),
        ExerciseNote(id: 4, midiNote: 60, startBeat: 6, durationBeats: 2, hand: Hand.right, finger: 1),
      ],
    ),
  ),
  SkillNode(
    id: 't1-do-re-mi',
    track: TrackId.postureAndNotes,
    title: 'Dó, Ré e Mi (Dedos 1–3)',
    description:
        'Suba e desça entre Dó 4, Ré 4 e Mi 4 mantendo os dedos curvados.',
    prerequisiteIds: ['t1-do-central'],
    baseXp: 45,
    exercise: PracticeExercise(
      id: 't1-do-re-mi',
      title: 'Dó, Ré e Mi (Dedos 1–3)',
      subtitle: 'Mão direita • dedos 1, 2 e 3',
      bpm: 64,
      notes: [
        ExerciseNote(id: 1, midiNote: 60, startBeat: 0, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 2, midiNote: 62, startBeat: 1, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 3, midiNote: 64, startBeat: 2, durationBeats: 2, hand: Hand.right, finger: 3),
        ExerciseNote(id: 4, midiNote: 62, startBeat: 4, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 5, midiNote: 60, startBeat: 5, durationBeats: 2, hand: Hand.right, finger: 1),
      ],
    ),
  ),
  SkillNode(
    id: 't1-boss-brilha',
    track: TrackId.postureAndNotes,
    title: 'Chefão: Brilha, Brilha, Estrelinha',
    description:
        'Música de domínio público. Alcance ao menos 80% para desbloquear Mão Direita e Mão Esquerda.',
    prerequisiteIds: ['t1-do-re-mi'],
    isBoss: true,
    minAccuracyToPass: 80.0,
    baseXp: 120,
    exercise: PracticeExercise(
      id: 't1-boss-brilha',
      title: 'Chefão: Brilha, Brilha, Estrelinha',
      subtitle: 'Domínio público • mínimo 80%',
      bpm: 72,
      notes: [
        ExerciseNote(id: 1, midiNote: 60, startBeat: 0, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 2, midiNote: 60, startBeat: 1, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 3, midiNote: 67, startBeat: 2, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 4, midiNote: 67, startBeat: 3, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 5, midiNote: 69, startBeat: 4, durationBeats: 1, hand: Hand.right, finger: 5),
        ExerciseNote(id: 6, midiNote: 69, startBeat: 5, durationBeats: 1, hand: Hand.right, finger: 5),
        ExerciseNote(id: 7, midiNote: 67, startBeat: 6, durationBeats: 2, hand: Hand.right, finger: 4),
        ExerciseNote(id: 8, midiNote: 65, startBeat: 8, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 9, midiNote: 65, startBeat: 9, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 10, midiNote: 64, startBeat: 10, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 11, midiNote: 64, startBeat: 11, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 12, midiNote: 62, startBeat: 12, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 13, midiNote: 62, startBeat: 13, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 14, midiNote: 60, startBeat: 14, durationBeats: 2, hand: Hand.right, finger: 1),
      ],
    ),
  ),

  // ── Trilha 2: Mão Direita ──────────────────────────────────────────────────
  SkillNode(
    id: 't2-cinco-dedos',
    track: TrackId.rightHand,
    title: 'Posição de 5 Dedos (Dó–Sol)',
    description:
        'Suba e desça com todos os 5 dedos da mão direita mantendo fluidez.',
    prerequisiteIds: ['t1-boss-brilha'],
    baseXp: 50,
    exercise: PracticeExercise(
      id: 't2-cinco-dedos',
      title: 'Posição de 5 Dedos (Dó–Sol)',
      subtitle: 'Mão direita • dedos 1 a 5',
      bpm: 68,
      notes: [
        ExerciseNote(id: 1, midiNote: 60, startBeat: 0, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 2, midiNote: 62, startBeat: 1, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 3, midiNote: 64, startBeat: 2, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 4, midiNote: 65, startBeat: 3, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 5, midiNote: 67, startBeat: 4, durationBeats: 2, hand: Hand.right, finger: 5),
        ExerciseNote(id: 6, midiNote: 65, startBeat: 6, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 7, midiNote: 64, startBeat: 7, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 8, midiNote: 62, startBeat: 8, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 9, midiNote: 60, startBeat: 9, durationBeats: 2, hand: Hand.right, finger: 1),
      ],
    ),
  ),
  SkillNode(
    id: 't2-saltos-melodicos',
    track: TrackId.rightHand,
    title: 'Saltos e Notas Repetidas',
    description: 'Pratique terças e quintas com precisão rítmica.',
    prerequisiteIds: ['t2-cinco-dedos'],
    baseXp: 55,
    exercise: PracticeExercise(
      id: 't2-saltos-melodicos',
      title: 'Saltos e Notas Repetidas',
      subtitle: 'Mão direita • terças e quintas',
      bpm: 74,
      notes: [
        ExerciseNote(id: 1, midiNote: 60, startBeat: 0, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 2, midiNote: 64, startBeat: 1, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 3, midiNote: 67, startBeat: 2, durationBeats: 1, hand: Hand.right, finger: 5),
        ExerciseNote(id: 4, midiNote: 64, startBeat: 3, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 5, midiNote: 62, startBeat: 4, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 6, midiNote: 65, startBeat: 5, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 7, midiNote: 64, startBeat: 6, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 8, midiNote: 60, startBeat: 7, durationBeats: 2, hand: Hand.right, finger: 1),
      ],
    ),
  ),
  SkillNode(
    id: 't2-boss-ode',
    track: TrackId.rightHand,
    title: 'Chefão: Ode à Alegria (Beethoven)',
    description:
        'Tema clássico em domínio público com baixos simples. Alcance ao menos 80%.',
    prerequisiteIds: ['t2-saltos-melodicos'],
    isBoss: true,
    minAccuracyToPass: 80.0,
    baseXp: 140,
    exercise: PracticeExercise(
      id: 't2-boss-ode',
      title: 'Chefão: Ode à Alegria',
      subtitle: 'Beethoven • domínio público • mín. 80%',
      bpm: 80,
      notes: [
        ExerciseNote(id: 1, midiNote: 48, startBeat: 0, durationBeats: 4, hand: Hand.left, finger: 5),
        ExerciseNote(id: 2, midiNote: 64, startBeat: 0, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 3, midiNote: 64, startBeat: 1, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 4, midiNote: 65, startBeat: 2, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 5, midiNote: 67, startBeat: 3, durationBeats: 1, hand: Hand.right, finger: 5),
        ExerciseNote(id: 6, midiNote: 55, startBeat: 4, durationBeats: 4, hand: Hand.left, finger: 1),
        ExerciseNote(id: 7, midiNote: 67, startBeat: 4, durationBeats: 1, hand: Hand.right, finger: 5),
        ExerciseNote(id: 8, midiNote: 65, startBeat: 5, durationBeats: 1, hand: Hand.right, finger: 4),
        ExerciseNote(id: 9, midiNote: 64, startBeat: 6, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 10, midiNote: 62, startBeat: 7, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 11, midiNote: 48, startBeat: 8, durationBeats: 4, hand: Hand.left, finger: 5),
        ExerciseNote(id: 12, midiNote: 60, startBeat: 8, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 13, midiNote: 60, startBeat: 9, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 14, midiNote: 62, startBeat: 10, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 15, midiNote: 64, startBeat: 11, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 16, midiNote: 55, startBeat: 12, durationBeats: 4, hand: Hand.left, finger: 1),
        ExerciseNote(id: 17, midiNote: 64, startBeat: 12, durationBeats: 1.5, hand: Hand.right, finger: 3),
        ExerciseNote(id: 18, midiNote: 62, startBeat: 13.5, durationBeats: 0.5, hand: Hand.right, finger: 2),
        ExerciseNote(id: 19, midiNote: 62, startBeat: 14, durationBeats: 2, hand: Hand.right, finger: 2),
      ],
    ),
  ),

  // ── Trilha 3: Mão Esquerda (ramificação paralela do DAG) ───────────────────
  SkillNode(
    id: 't3-baixos-do-sol',
    track: TrackId.leftHand,
    title: 'Baixos em Dó 3 e Sol 3',
    description:
        'Estabilize a mão esquerda alternando a tônica (Dó 3) e a quinta (Sol 3).',
    prerequisiteIds: ['t1-boss-brilha'],
    baseXp: 50,
    exercise: PracticeExercise(
      id: 't3-baixos-do-sol',
      title: 'Baixos em Dó 3 e Sol 3',
      subtitle: 'Mão esquerda • dedos 5 e 1',
      bpm: 64,
      notes: [
        ExerciseNote(id: 1, midiNote: 48, startBeat: 0, durationBeats: 2, hand: Hand.left, finger: 5),
        ExerciseNote(id: 2, midiNote: 55, startBeat: 2, durationBeats: 2, hand: Hand.left, finger: 1),
        ExerciseNote(id: 3, midiNote: 48, startBeat: 4, durationBeats: 2, hand: Hand.left, finger: 5),
        ExerciseNote(id: 4, midiNote: 55, startBeat: 6, durationBeats: 2, hand: Hand.left, finger: 1),
      ],
    ),
  ),
  SkillNode(
    id: 't3-cinco-dedos-me',
    track: TrackId.leftHand,
    title: 'Posição de 5 Dedos (Mão Esquerda)',
    description:
        'Suba e desça de Dó 3 a Sol 3 com os dedos 5 a 1 da mão esquerda.',
    prerequisiteIds: ['t3-baixos-do-sol'],
    baseXp: 55,
    exercise: PracticeExercise(
      id: 't3-cinco-dedos-me',
      title: 'Posição de 5 Dedos (Mão Esquerda)',
      subtitle: 'Mão esquerda • dedos 5 a 1',
      bpm: 66,
      notes: [
        ExerciseNote(id: 1, midiNote: 48, startBeat: 0, durationBeats: 1, hand: Hand.left, finger: 5),
        ExerciseNote(id: 2, midiNote: 50, startBeat: 1, durationBeats: 1, hand: Hand.left, finger: 4),
        ExerciseNote(id: 3, midiNote: 52, startBeat: 2, durationBeats: 1, hand: Hand.left, finger: 3),
        ExerciseNote(id: 4, midiNote: 53, startBeat: 3, durationBeats: 1, hand: Hand.left, finger: 2),
        ExerciseNote(id: 5, midiNote: 55, startBeat: 4, durationBeats: 2, hand: Hand.left, finger: 1),
        ExerciseNote(id: 6, midiNote: 53, startBeat: 6, durationBeats: 1, hand: Hand.left, finger: 2),
        ExerciseNote(id: 7, midiNote: 52, startBeat: 7, durationBeats: 1, hand: Hand.left, finger: 3),
        ExerciseNote(id: 8, midiNote: 50, startBeat: 8, durationBeats: 1, hand: Hand.left, finger: 4),
        ExerciseNote(id: 9, midiNote: 48, startBeat: 9, durationBeats: 2, hand: Hand.left, finger: 5),
      ],
    ),
  ),
  SkillNode(
    id: 't3-boss-frere',
    track: TrackId.leftHand,
    title: 'Chefão: Frère Jacques',
    description:
        'Canção tradicional de domínio público liderada pela mão esquerda. Mínimo 80%.',
    prerequisiteIds: ['t3-cinco-dedos-me'],
    isBoss: true,
    minAccuracyToPass: 80.0,
    baseXp: 140,
    exercise: PracticeExercise(
      id: 't3-boss-frere',
      title: 'Chefão: Frère Jacques',
      subtitle: 'Domínio público • mínimo 80%',
      bpm: 76,
      notes: [
        ExerciseNote(id: 1, midiNote: 48, startBeat: 0, durationBeats: 1, hand: Hand.left, finger: 5),
        ExerciseNote(id: 2, midiNote: 50, startBeat: 1, durationBeats: 1, hand: Hand.left, finger: 4),
        ExerciseNote(id: 3, midiNote: 52, startBeat: 2, durationBeats: 1, hand: Hand.left, finger: 3),
        ExerciseNote(id: 4, midiNote: 48, startBeat: 3, durationBeats: 1, hand: Hand.left, finger: 5),
        ExerciseNote(id: 5, midiNote: 52, startBeat: 4, durationBeats: 1, hand: Hand.left, finger: 3),
        ExerciseNote(id: 6, midiNote: 53, startBeat: 5, durationBeats: 1, hand: Hand.left, finger: 2),
        ExerciseNote(id: 7, midiNote: 55, startBeat: 6, durationBeats: 2, hand: Hand.left, finger: 1),
        ExerciseNote(id: 8, midiNote: 60, startBeat: 8, durationBeats: 1, hand: Hand.right, finger: 1),
        ExerciseNote(id: 9, midiNote: 62, startBeat: 9, durationBeats: 1, hand: Hand.right, finger: 2),
        ExerciseNote(id: 10, midiNote: 64, startBeat: 10, durationBeats: 1, hand: Hand.right, finger: 3),
        ExerciseNote(id: 11, midiNote: 60, startBeat: 11, durationBeats: 1, hand: Hand.right, finger: 1),
      ],
    ),
  ),
];

SkillNode? findSkillNodeById(
  String id, {
  List<SkillNode> tree = kInitialSkillTree,
}) {
  for (final node in tree) {
    if (node.id == id) return node;
  }
  return null;
}

/// Validates that all prerequisites exist and the graph has zero cycles (Kahn's algorithm).
bool validateDagAcyclic(List<SkillNode> nodes) {
  final ids = {for (final n in nodes) n.id};
  final inDegree = {for (final n in nodes) n.id: 0};
  final adjacency = {for (final n in nodes) n.id: <String>[]};

  for (final node in nodes) {
    for (final pre in node.prerequisiteIds) {
      if (!ids.contains(pre)) return false;
      adjacency[pre]!.add(node.id);
      inDegree[node.id] = inDegree[node.id]! + 1;
    }
  }

  final queue = <String>[
    for (final entry in inDegree.entries)
      if (entry.value == 0) entry.key,
  ];
  var visited = 0;

  while (queue.isNotEmpty) {
    final current = queue.removeAt(0);
    visited++;
    for (final next in adjacency[current]!) {
      inDegree[next] = inDegree[next]! - 1;
      if (inDegree[next] == 0) {
        queue.add(next);
      }
    }
  }

  return visited == nodes.length;
}
