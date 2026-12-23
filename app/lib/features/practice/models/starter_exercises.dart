import 'exercise_models.dart';

const List<PracticeExercise> kStarterExercises = [
  PracticeExercise(
    id: 'p1-do-central',
    title: 'Encontrando o Dó Central',
    subtitle: 'Mão direita • dedo 1 • pulso constante',
    bpm: 60,
    beatsPerMeasure: 4,
    notes: [
      ExerciseNote(id: 1, midiNote: 60, startBeat: 0, durationBeats: 2, hand: Hand.right, finger: 1),
      ExerciseNote(id: 2, midiNote: 60, startBeat: 2, durationBeats: 2, hand: Hand.right, finger: 1),
      ExerciseNote(id: 3, midiNote: 60, startBeat: 4, durationBeats: 2, hand: Hand.right, finger: 1),
      ExerciseNote(id: 4, midiNote: 60, startBeat: 6, durationBeats: 2, hand: Hand.right, finger: 1),
    ],
  ),
  PracticeExercise(
    id: 'p2-cinco-dedos-md',
    title: 'Posição de 5 Dedos — Mão Direita',
    subtitle: 'Dó 4 a Sol 4 • dedos 1 a 5',
    bpm: 68,
    beatsPerMeasure: 4,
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
  PracticeExercise(
    id: 'p3-maos-alternadas',
    title: 'Mãos Alternadas (Dó–Sol)',
    subtitle: 'ME (lilás) e MD (azul) • dedos 1–5',
    bpm: 66,
    beatsPerMeasure: 4,
    notes: [
      // Mão esquerda C3 -> G3
      ExerciseNote(id: 1, midiNote: 48, startBeat: 0, durationBeats: 1, hand: Hand.left, finger: 5),
      ExerciseNote(id: 2, midiNote: 50, startBeat: 1, durationBeats: 1, hand: Hand.left, finger: 4),
      ExerciseNote(id: 3, midiNote: 52, startBeat: 2, durationBeats: 1, hand: Hand.left, finger: 3),
      ExerciseNote(id: 4, midiNote: 55, startBeat: 3, durationBeats: 1, hand: Hand.left, finger: 1),
      // Mão direita C4 -> G4
      ExerciseNote(id: 5, midiNote: 60, startBeat: 4, durationBeats: 1, hand: Hand.right, finger: 1),
      ExerciseNote(id: 6, midiNote: 62, startBeat: 5, durationBeats: 1, hand: Hand.right, finger: 2),
      ExerciseNote(id: 7, midiNote: 64, startBeat: 6, durationBeats: 1, hand: Hand.right, finger: 3),
      ExerciseNote(id: 8, midiNote: 67, startBeat: 7, durationBeats: 1, hand: Hand.right, finger: 5),
      // Volta alternada
      ExerciseNote(id: 9, midiNote: 55, startBeat: 8, durationBeats: 1, hand: Hand.left, finger: 1),
      ExerciseNote(id: 10, midiNote: 64, startBeat: 9, durationBeats: 1, hand: Hand.right, finger: 3),
      ExerciseNote(id: 11, midiNote: 52, startBeat: 10, durationBeats: 1, hand: Hand.left, finger: 3),
      ExerciseNote(id: 12, midiNote: 62, startBeat: 11, durationBeats: 1, hand: Hand.right, finger: 2),
      ExerciseNote(id: 13, midiNote: 48, startBeat: 12, durationBeats: 2, hand: Hand.left, finger: 5),
      ExerciseNote(id: 14, midiNote: 60, startBeat: 12, durationBeats: 2, hand: Hand.right, finger: 1),
    ],
  ),
  PracticeExercise(
    id: 'p4-ode-alegria',
    title: 'Ode à Alegria (Tema)',
    subtitle: 'Melodia MD + baixos simples ME',
    bpm: 80,
    beatsPerMeasure: 4,
    notes: [
      // Compasso 1
      ExerciseNote(id: 1, midiNote: 48, startBeat: 0, durationBeats: 4, hand: Hand.left, finger: 5),
      ExerciseNote(id: 2, midiNote: 64, startBeat: 0, durationBeats: 1, hand: Hand.right, finger: 3),
      ExerciseNote(id: 3, midiNote: 64, startBeat: 1, durationBeats: 1, hand: Hand.right, finger: 3),
      ExerciseNote(id: 4, midiNote: 65, startBeat: 2, durationBeats: 1, hand: Hand.right, finger: 4),
      ExerciseNote(id: 5, midiNote: 67, startBeat: 3, durationBeats: 1, hand: Hand.right, finger: 5),
      // Compasso 2
      ExerciseNote(id: 6, midiNote: 55, startBeat: 4, durationBeats: 4, hand: Hand.left, finger: 1),
      ExerciseNote(id: 7, midiNote: 67, startBeat: 4, durationBeats: 1, hand: Hand.right, finger: 5),
      ExerciseNote(id: 8, midiNote: 65, startBeat: 5, durationBeats: 1, hand: Hand.right, finger: 4),
      ExerciseNote(id: 9, midiNote: 64, startBeat: 6, durationBeats: 1, hand: Hand.right, finger: 3),
      ExerciseNote(id: 10, midiNote: 62, startBeat: 7, durationBeats: 1, hand: Hand.right, finger: 2),
      // Compasso 3
      ExerciseNote(id: 11, midiNote: 48, startBeat: 8, durationBeats: 4, hand: Hand.left, finger: 5),
      ExerciseNote(id: 12, midiNote: 60, startBeat: 8, durationBeats: 1, hand: Hand.right, finger: 1),
      ExerciseNote(id: 13, midiNote: 60, startBeat: 9, durationBeats: 1, hand: Hand.right, finger: 1),
      ExerciseNote(id: 14, midiNote: 62, startBeat: 10, durationBeats: 1, hand: Hand.right, finger: 2),
      ExerciseNote(id: 15, midiNote: 64, startBeat: 11, durationBeats: 1, hand: Hand.right, finger: 3),
      // Compasso 4
      ExerciseNote(id: 16, midiNote: 55, startBeat: 12, durationBeats: 4, hand: Hand.left, finger: 1),
      ExerciseNote(id: 17, midiNote: 64, startBeat: 12, durationBeats: 1.5, hand: Hand.right, finger: 3),
      ExerciseNote(id: 18, midiNote: 62, startBeat: 13.5, durationBeats: 0.5, hand: Hand.right, finger: 2),
      ExerciseNote(id: 19, midiNote: 62, startBeat: 14, durationBeats: 2, hand: Hand.right, finger: 2),
    ],
  ),
];
