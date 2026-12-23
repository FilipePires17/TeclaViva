import type { FastifyInstance } from 'fastify';
import type { DataStore } from '../db/store.js';

export async function registerLessonRoutes(
  app: FastifyInstance,
  store: DataStore,
): Promise<void> {
  app.get('/lessons', async () => {
    const lessons = await store.listLessons();
    return { lessons };
  });

  app.get<{ Params: { id: string } }>('/lessons/:id', async (request, reply) => {
    const lesson = await store.getLessonById(request.params.id);
    if (!lesson) {
      return reply.code(404).send({
        error: 'LESSON_NOT_FOUND',
        message: 'Lição não encontrada.',
      });
    }
    return { lesson };
  });
}
