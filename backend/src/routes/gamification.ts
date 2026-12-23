import type { FastifyInstance } from 'fastify';
import type { DataStore } from '../db/store.js';
import { computeGamificationProfile } from '../gamification/rules.js';

export async function registerGamificationRoutes(
  app: FastifyInstance,
  store: DataStore,
): Promise<void> {
  app.get(
    '/profile/gamification',
    {
      preHandler: async (request, reply) => {
        try {
          await request.jwtVerify();
        } catch {
          return reply.code(401).send({
            error: 'UNAUTHORIZED',
            message: 'Token inválido ou ausente.',
          });
        }
      },
    },
    async (request, reply) => {
      const { sub } = request.user as { sub: string };
      const user = await store.findUserById(sub);
      if (!user) {
        return reply.code(404).send({
          error: 'USER_NOT_FOUND',
          message: 'Usuário não encontrado.',
        });
      }
      const events = await store.listUserPracticeEvents(sub);
      const profile = computeGamificationProfile(events, user.timezone);
      return reply.send(profile);
    },
  );
}
