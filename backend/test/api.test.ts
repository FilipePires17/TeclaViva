import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { InMemoryDataStore } from '../src/db/store.js';

describe('TeclaViva API (Fase 1)', () => {
  it('GET /health returns ok status', async () => {
    const app = await buildApp({
      store: new InMemoryDataStore(),
      jwtSecret: 'test-secret-key',
    });

    const response = await app.inject({
      method: 'GET',
      url: '/health',
    });

    expect(response.statusCode).toBe(200);
    const body = response.json();
    expect(body.status).toBe('ok');
    expect(body.service).toBe('tecla-viva-api');
    expect(body.database).toBe('ok');

    await app.close();
  });

  it('registers a user, prevents duplicates, and handles login', async () => {
    const app = await buildApp({
      store: new InMemoryDataStore(),
      jwtSecret: 'test-secret-key',
    });

    const registerRes = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: {
        email: 'ana@teclaviva.app',
        displayName: 'Ana Pianista',
        password: 'password123',
      },
    });
    expect(registerRes.statusCode).toBe(201);
    const registerBody = registerRes.json();
    expect(registerBody.token).toBeTruthy();
    expect(registerBody.user.email).toBe('ana@teclaviva.app');

    const duplicateRes = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: {
        email: 'ana@teclaviva.app',
        displayName: 'Ana 2',
        password: 'password123',
      },
    });
    expect(duplicateRes.statusCode).toBe(409);

    const wrongLogin = await app.inject({
      method: 'POST',
      url: '/auth/login',
      payload: {
        email: 'ana@teclaviva.app',
        password: 'wrong-password',
      },
    });
    expect(wrongLogin.statusCode).toBe(401);

    const validLogin = await app.inject({
      method: 'POST',
      url: '/auth/login',
      payload: {
        email: 'ana@teclaviva.app',
        password: 'password123',
      },
    });
    expect(validLogin.statusCode).toBe(200);
    expect(validLogin.json().token).toBeTruthy();

    await app.close();
  });

  it('lists starter lessons and returns 404 for unknown lesson', async () => {
    const app = await buildApp({
      store: new InMemoryDataStore(),
      jwtSecret: 'test-secret-key',
    });

    const listRes = await app.inject({
      method: 'GET',
      url: '/lessons',
    });
    expect(listRes.statusCode).toBe(200);
    expect(listRes.json().lessons).toHaveLength(9);

    const missingRes = await app.inject({
      method: 'GET',
      url: '/lessons/nao-existe',
    });
    expect(missingRes.statusCode).toBe(404);

    await app.close();
  });

  it('syncs practice events idempotently with JWT protection', async () => {
    const app = await buildApp({
      store: new InMemoryDataStore(),
      jwtSecret: 'test-secret-key',
    });

    const eventId = randomUUID();
    const unauthRes = await app.inject({
      method: 'POST',
      url: '/sync/events',
      payload: {
        events: [
          {
            id: eventId,
            eventType: 'nota_acertada',
            payload: { midi: 60 },
            clientTimestamp: new Date().toISOString(),
          },
        ],
      },
    });
    expect(unauthRes.statusCode).toBe(401);

    const reg = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: {
        email: 'joao@teclaviva.app',
        displayName: 'João',
        password: 'password123',
      },
    });
    const token = reg.json().token as string;

    const firstSync = await app.inject({
      method: 'POST',
      url: '/sync/events',
      headers: { authorization: `Bearer ${token}` },
      payload: {
        events: [
          {
            id: eventId,
            lessonId: 'p1-do-central',
            eventType: 'nota_acertada',
            payload: { midi: 60 },
            clientTimestamp: new Date().toISOString(),
          },
        ],
      },
    });
    expect(firstSync.statusCode).toBe(200);
    expect(firstSync.json().acceptedIds).toEqual([eventId]);
    expect(firstSync.json().duplicateIds).toEqual([]);

    const secondSync = await app.inject({
      method: 'POST',
      url: '/sync/events',
      headers: { authorization: `Bearer ${token}` },
      payload: {
        events: [
          {
            id: eventId,
            lessonId: 'p1-do-central',
            eventType: 'nota_acertada',
            payload: { midi: 60 },
            clientTimestamp: new Date().toISOString(),
          },
        ],
      },
    });
    expect(secondSync.statusCode).toBe(200);
    expect(secondSync.json().acceptedIds).toEqual([]);
    expect(secondSync.json().duplicateIds).toEqual([eventId]);

    await app.close();
  });
});
