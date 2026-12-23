import { randomUUID } from 'node:crypto';
import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { DataStore } from '../db/store.js';
import { hashPassword, verifyPassword } from '../utils/password.js';

const registerBodySchema = z.object({
  email: z.string().email(),
  displayName: z.string().min(2).max(80),
  password: z.string().min(6).max(128),
  timezone: z.string().min(1).max(64).default('America/Sao_Paulo'),
});

const loginBodySchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

export async function registerAuthRoutes(
  app: FastifyInstance,
  store: DataStore,
): Promise<void> {
  app.post('/auth/register', async (request, reply) => {
    const body = registerBodySchema.parse(request.body);
    const passwordHash = await hashPassword(body.password);

    try {
      const user = await store.createUser({
        id: randomUUID(),
        email: body.email,
        displayName: body.displayName,
        passwordHash,
        timezone: body.timezone,
      });

      const token = app.jwt.sign({
        sub: user.id,
        email: user.email,
      });

      return reply.code(201).send({
        token,
        user: {
          id: user.id,
          email: user.email,
          displayName: user.displayName,
          timezone: user.timezone,
          createdAt: user.createdAt,
        },
      });
    } catch (err) {
      if ((err as { code?: string }).code === '23505') {
        return reply.code(409).send({
          error: 'EMAIL_ALREADY_EXISTS',
          message: 'Este e-mail já está cadastrado.',
        });
      }
      throw err;
    }
  });

  app.post('/auth/login', async (request, reply) => {
    const body = loginBodySchema.parse(request.body);
    const user = await store.findUserByEmail(body.email);

    if (!user) {
      return reply.code(401).send({
        error: 'INVALID_CREDENTIALS',
        message: 'E-mail ou senha inválidos.',
      });
    }

    const ok = await verifyPassword(body.password, user.passwordHash);
    if (!ok) {
      return reply.code(401).send({
        error: 'INVALID_CREDENTIALS',
        message: 'E-mail ou senha inválidos.',
      });
    }

    const token = app.jwt.sign({
      sub: user.id,
      email: user.email,
    });

    return reply.send({
      token,
      user: {
        id: user.id,
        email: user.email,
        displayName: user.displayName,
        timezone: user.timezone,
        createdAt: user.createdAt,
      },
    });
  });
}
