import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { InMemoryDataStore } from '../src/db/store.js';
import {
  computeStreakDays,
  validatePracticeEvent,
} from '../src/gamification/rules.js';

describe('Gamificação & Anti-fraude (Fase 3)', () => {
  it('rejects future timestamps, invalid accuracy, and impossible duration', () => {
    const now = new Date('2026-12-22T20:00:00.000Z');

    const future = validatePracticeEvent(
      {
        id: randomUUID(),
        eventType: 'licao_concluida',
        payload: {},
        clientTimestamp: '2026-12-22T20:10:00.000Z',
      },
      now,
    );
    expect(future?.reason).toBe('FUTURE_TIMESTAMP');

    const badAcc = validatePracticeEvent(
      {
        id: randomUUID(),
        eventType: 'licao_concluida',
        payload: { accuracyPercent: 140 },
        clientTimestamp: '2026-12-22T19:59:00.000Z',
      },
      now,
    );
    expect(badAcc?.reason).toBe('INVALID_ACCURACY');

    const tooFast = validatePracticeEvent(
      {
        id: randomUUID(),
        eventType: 'licao_concluida',
        payload: { durationSec: 0.5 },
        clientTimestamp: '2026-12-22T19:59:00.000Z',
      },
      now,
    );
    expect(tooFast?.reason).toBe('IMPOSSIBLE_DURATION');
  });

  it('computes streak respecting user timezone across UTC midnight', () => {
    const events = [
      {
        id: randomUUID(),
        eventType: 'licao_concluida',
        payload: {},
        // 2026-12-20 22:00 BRT (2026-12-21 01:00 UTC)
        clientTimestamp: '2026-12-21T01:00:00.000Z',
      },
      {
        id: randomUUID(),
        eventType: 'licao_concluida',
        payload: {},
        // 2026-12-21 21:00 BRT (2026-12-22 00:00 UTC)
        clientTimestamp: '2026-12-22T00:00:00.000Z',
      },
    ];

    expect(computeStreakDays(events, 'America/Sao_Paulo')).toBe(2);
  });

  it('returns gamification profile via GET /profile/gamification', async () => {
    const app = await buildApp({
      store: new InMemoryDataStore(),
      jwtSecret: 'test-secret-key',
    });

    const reg = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: {
        email: 'bia@teclaviva.app',
        displayName: 'Bia',
        password: 'password123',
        timezone: 'America/Sao_Paulo',
      },
    });
    const token = reg.json().token as string;

    const validId = randomUUID();
    const invalidId = randomUUID();
    const syncRes = await app.inject({
      method: 'POST',
      url: '/sync/events',
      headers: { authorization: `Bearer ${token}` },
      payload: {
        events: [
          {
            id: validId,
            lessonId: 't1-do-central',
            eventType: 'licao_concluida',
            payload: { accuracyPercent: 95, passed: true, xp: 120, durationSec: 18 },
            clientTimestamp: new Date(Date.now() - 60_000).toISOString(),
          },
          {
            id: invalidId,
            lessonId: 't1-do-re-mi',
            eventType: 'licao_concluida',
            payload: { accuracyPercent: 150, passed: true, xp: 999 },
            clientTimestamp: new Date(Date.now() - 30_000).toISOString(),
          },
        ],
      },
    });
    expect(syncRes.statusCode).toBe(200);
    expect(syncRes.json().acceptedIds).toEqual([validId]);
    expect(syncRes.json().rejectedEvents).toEqual([
      { id: invalidId, reason: 'INVALID_ACCURACY' },
    ]);

    const profileRes = await app.inject({
      method: 'GET',
      url: '/profile/gamification',
      headers: { authorization: `Bearer ${token}` },
    });
    expect(profileRes.statusCode).toBe(200);
    const profile = profileRes.json();
    expect(profile.totalXp).toBe(120);
    expect(profile.level).toBe(2);
    expect(profile.streakDays).toBe(1);
    expect(profile.completedLessonIds).toEqual(['t1-do-central']);

    await app.close();
  });
});
