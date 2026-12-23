import 'dotenv/config';
import { buildApp } from './app.js';
import { loadEnv } from './config/env.js';
import { PostgresDataStore } from './db/store.js';

async function start(): Promise<void> {
  const env = loadEnv();
  const store = new PostgresDataStore(env.DATABASE_URL);

  const dbOk = await store.ping();
  if (!dbOk) {
    console.warn(
      '[TeclaViva API] PostgreSQL não respondeu. Suba o banco com: docker compose up -d',
    );
  }

  const app = await buildApp({
    store,
    jwtSecret: env.JWT_SECRET,
  });

  await app.listen({ port: env.PORT, host: env.HOST });
  console.log(`[TeclaViva API] Rodando em http://${env.HOST}:${env.PORT}`);
}

start().catch((err) => {
  console.error('[TeclaViva API] Falha ao iniciar:', err);
  process.exit(1);
});
