import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { DataStore, PracticeEventInput } from '../db/store.js';
import {
  type EventRejection,
  validatePracticeEvent,
} from '../gamification/rules.js';

const syncEventsBodySchema = z.object({
  events: z
    .array(
      z.object({
        id: z.string().uuid(),
        lessonId: z.string().min(1).nullable().optional(),
        eventType: z.string().min(1).max(64),
        payload: z.record(z.unknown()).default({}),
        clientTimestamp: z.string().datetime(),
      }),
    )
    .max(500),
});

export async function registerSyncRoutes(
  app: FastifyInstance,
  store: DataStore,
): Promise<void> {
  app.post(
    '/sync/events',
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
      const body = syncEventsBodySchema.parse(request.body);
      const user = request.user as { sub: string };
      const now = new Date();

      const validEvents: PracticeEventInput[] = [];
      const rejectedEvents: EventRejection[] = [];

      for (const event of body.events) {
        const rejection = validatePracticeEvent(event, now);
        if (rejection) {
          rejectedEvents.push(rejection);
        } else {
          validEvents.push(event);
        }
      }

      const result = await store.upsertPracticeEvents(user.sub, validEvents);
      return reply.send({
        ...result,
        rejectedEvents,
      });
    },
  );
}
