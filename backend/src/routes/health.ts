import type { FastifyInstance } from 'fastify';
import type { DataStore } from '../db/store.js';

export async function registerHealthRoutes(
  app: FastifyInstance,
  store: DataStore,
): Promise<void> {
  app.get('/health', async () => {
    const dbOk = await store.ping();
    return {
      status: 'ok',
      service: 'tecla-viva-api',
      database: dbOk ? 'ok' : 'degraded',
      timestamp: new Date().toISOString(),
    };
  });
}
