import type { PracticeEventInput } from '../db/store.js';

export interface EventRejection {
  id: string;
  reason: string;
}

export interface GamificationProfile {
  totalXp: number;
  level: number;
  streakDays: number;
  timezone: string;
  completedLessonIds: string[];
  totalEvents: number;
}

const MAX_FUTURE_SKEW_MS = 5 * 60 * 1000;

export function validatePracticeEvent(
  event: PracticeEventInput,
  now: Date = new Date(),
): EventRejection | null {
  const clientMs = Date.parse(event.clientTimestamp);
  if (Number.isNaN(clientMs)) {
    return { id: event.id, reason: 'INVALID_TIMESTAMP' };
  }
  if (clientMs > now.getTime() + MAX_FUTURE_SKEW_MS) {
    return { id: event.id, reason: 'FUTURE_TIMESTAMP' };
  }

  const accuracy = event.payload.accuracyPercent;
  if (typeof accuracy === 'number' && (accuracy < 0 || accuracy > 100)) {
    return { id: event.id, reason: 'INVALID_ACCURACY' };
  }

  const speed = event.payload.speedFactor;
  if (typeof speed === 'number' && (speed < 0.5 || speed > 1.0)) {
    return { id: event.id, reason: 'INVALID_SPEED' };
  }

  const durationSec = event.payload.durationSec;
  if (
    event.eventType === 'licao_concluida' &&
    typeof durationSec === 'number' &&
    durationSec < 2
  ) {
    return { id: event.id, reason: 'IMPOSSIBLE_DURATION' };
  }

  return null;
}

export function toLocalDateKey(isoTimestamp: string, timezone: string): string {
  const date = new Date(isoTimestamp);
  try {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: timezone,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(date);
  } catch {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: 'UTC',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(date);
  }
}

function dateKeyToEpochDay(dateKey: string): number {
  const [y, m, d] = dateKey.split('-').map(Number);
  return Math.floor(Date.UTC(y, m - 1, d) / 86_400_000);
}

export function computeLevel(totalXp: number): number {
  let lvl = 1;
  let remaining = Math.max(0, totalXp);
  while (remaining >= 100 + (lvl - 1) * 50) {
    remaining -= 100 + (lvl - 1) * 50;
    lvl++;
  }
  return lvl;
}

export function computeStreakDays(
  events: PracticeEventInput[],
  timezone: string,
): number {
  if (events.length === 0) return 0;

  const uniqueDays = Array.from(
    new Set(events.map((e) => toLocalDateKey(e.clientTimestamp, timezone))),
  )
    .map(dateKeyToEpochDay)
    .sort((a, b) => b - a);

  let streak = 1;
  for (let i = 1; i < uniqueDays.length; i++) {
    if (uniqueDays[i - 1] - uniqueDays[i] === 1) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}

export function computeGamificationProfile(
  events: PracticeEventInput[],
  timezone: string,
): GamificationProfile {
  let totalXp = 0;
  const completedLessons = new Set<string>();

  for (const event of events) {
    const xpValue = event.payload.xp;
    if (typeof xpValue === 'number' && Number.isFinite(xpValue) && xpValue > 0) {
      totalXp += Math.round(xpValue);
    }
    if (
      event.eventType === 'licao_concluida' &&
      event.lessonId &&
      event.payload.passed !== false
    ) {
      completedLessons.add(event.lessonId);
    }
  }

  return {
    totalXp,
    level: computeLevel(totalXp),
    streakDays: computeStreakDays(events, timezone),
    timezone,
    completedLessonIds: Array.from(completedLessons),
    totalEvents: events.length,
  };
}
