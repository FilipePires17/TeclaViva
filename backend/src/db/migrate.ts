import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import pg from 'pg';
import { loadEnv } from '../config/env.js';
import { INITIAL_LESSONS } from './seed.js';

const __dirname = dirname(fileURLToPath(import.meta.url));

async function migrate(): Promise<void> {
  const env = loadEnv();
  const pool = new pg.Pool({ connectionString: env.DATABASE_URL });

  try {
    const schemaPath = join(__dirname, 'schema.sql');
    const sql = await readFile(schemaPath, 'utf-8');
    await pool.query(sql);

    for (const lesson of INITIAL_LESSONS) {
      await pool.query(
        `INSERT INTO lessons (id, track_slug, title, description, order_index, difficulty, bpm, payload_json)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8::jsonb)
         ON CONFLICT (id) DO UPDATE SET
           track_slug = EXCLUDED.track_slug,
           title = EXCLUDED.title,
           description = EXCLUDED.description,
           order_index = EXCLUDED.order_index,
           difficulty = EXCLUDED.difficulty,
           bpm = EXCLUDED.bpm,
           payload_json = EXCLUDED.payload_json`,
        [
          lesson.id,
          lesson.trackSlug,
          lesson.title,
          lesson.description,
          lesson.orderIndex,
          lesson.difficulty,
          lesson.bpm,
          JSON.stringify(lesson.payloadJson),
        ],
      );
    }

    console.log(
      `Migration complete. Seeded ${INITIAL_LESSONS.length} starter lessons.`,
    );
  } finally {
    await pool.end();
  }
}

migrate().catch((err) => {
  console.error('Migration failed:', err);
  process.exit(1);
});
