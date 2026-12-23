import cors from '@fastify/cors';
import jwt from '@fastify/jwt';
import Fastify, { type FastifyInstance } from 'fastify';
import { ZodError } from 'zod';
import type { DataStore } from './db/store.js';
import { registerAuthRoutes } from './routes/auth.js';
import { registerGamificationRoutes } from './routes/gamification.js';
import { registerHealthRoutes } from './routes/health.js';
import { registerLessonRoutes } from './routes/lessons.js';
import { registerSyncRoutes } from './routes/sync.js';

export interface BuildAppOptions {
  store: DataStore;
  jwtSecret: string;
}

export async function buildApp(options: BuildAppOptions): Promise<FastifyInstance> {
  const app = Fastify({ logger: false });

  await app.register(cors, { origin: true });
  await app.register(jwt, { secret: options.jwtSecret });

  app.setErrorHandler((error, _request, reply) => {
    if (error instanceof ZodError) {
      return reply.code(400).send({
        error: 'VALIDATION_ERROR',
        issues: error.issues,
      });
    }
    throw error;
  });

  await registerHealthRoutes(app, options.store);
  await registerAuthRoutes(app, options.store);
  await registerGamificationRoutes(app, options.store);
  await registerLessonRoutes(app, options.store);
  await registerSyncRoutes(app, options.store);

  return app;
}
