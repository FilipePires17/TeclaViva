import pg from 'pg';
import { INITIAL_LESSONS, type LessonRecord } from './seed.js';

export interface UserRecord {
  id: string;
  email: string;
  displayName: string;
  passwordHash: string;
  timezone: string;
  createdAt: string;
}

export interface PracticeEventInput {
  id: string;
  lessonId?: string | null;
  eventType: string;
  payload: Record<string, unknown>;
  clientTimestamp: string;
}

export interface SyncEventsResult {
  acceptedIds: string[];
  duplicateIds: string[];
  serverTimestamp: string;
}

export interface DataStore {
  ping(): Promise<boolean>;
  createUser(input: Omit<UserRecord, 'createdAt'>): Promise<UserRecord>;
  findUserByEmail(email: string): Promise<UserRecord | null>;
  findUserById(id: string): Promise<UserRecord | null>;
  listLessons(): Promise<LessonRecord[]>;
  getLessonById(id: string): Promise<LessonRecord | null>;
  upsertPracticeEvents(
    userId: string,
    events: PracticeEventInput[],
  ): Promise<SyncEventsResult>;
  listUserPracticeEvents(userId: string): Promise<PracticeEventInput[]>;
  close?(): Promise<void>;
}

export class InMemoryDataStore implements DataStore {
  private readonly users = new Map<string, UserRecord>();
  private readonly lessons = new Map<string, LessonRecord>();
  private readonly events = new Map<string, PracticeEventInput & { userId: string }>();

  constructor(seedLessons: LessonRecord[] = INITIAL_LESSONS) {
    for (const lesson of seedLessons) {
      this.lessons.set(lesson.id, lesson);
    }
  }

  async ping(): Promise<boolean> {
    return true;
  }

  async createUser(input: Omit<UserRecord, 'createdAt'>): Promise<UserRecord> {
    const email = input.email.toLowerCase();
    for (const existing of this.users.values()) {
      if (existing.email === email) {
        const err = new Error('EMAIL_ALREADY_EXISTS');
        (err as { code?: string }).code = '23505';
        throw err;
      }
    }
    const record: UserRecord = {
      ...input,
      email,
      createdAt: new Date().toISOString(),
    };
    this.users.set(record.id, record);
    return record;
  }

  async findUserByEmail(email: string): Promise<UserRecord | null> {
    const normalized = email.toLowerCase();
    for (const user of this.users.values()) {
      if (user.email === normalized) return user;
    }
    return null;
  }

  async findUserById(id: string): Promise<UserRecord | null> {
    return this.users.get(id) ?? null;
  }

  async listLessons(): Promise<LessonRecord[]> {
    return Array.from(this.lessons.values()).sort(
      (a, b) => a.orderIndex - b.orderIndex,
    );
  }

  async getLessonById(id: string): Promise<LessonRecord | null> {
    return this.lessons.get(id) ?? null;
  }

  async upsertPracticeEvents(
    userId: string,
    events: PracticeEventInput[],
  ): Promise<SyncEventsResult> {
    const acceptedIds: string[] = [];
    const duplicateIds: string[] = [];

    for (const event of events) {
      if (this.events.has(event.id)) {
        duplicateIds.push(event.id);
      } else {
        this.events.set(event.id, { ...event, userId });
        acceptedIds.push(event.id);
      }
    }

    return {
      acceptedIds,
      duplicateIds,
      serverTimestamp: new Date().toISOString(),
    };
  }

  async listUserPracticeEvents(userId: string): Promise<PracticeEventInput[]> {
    const rows: PracticeEventInput[] = [];
    for (const ev of this.events.values()) {
      if (ev.userId === userId) {
        rows.push({
          id: ev.id,
          lessonId: ev.lessonId,
          eventType: ev.eventType,
          payload: ev.payload,
          clientTimestamp: ev.clientTimestamp,
        });
      }
    }
    return rows;
  }
}

export class PostgresDataStore implements DataStore {
  private readonly pool: pg.Pool;

  constructor(databaseUrl: string) {
    this.pool = new pg.Pool({ connectionString: databaseUrl });
  }

  async ping(): Promise<boolean> {
    try {
      await this.pool.query('SELECT 1');
      return true;
    } catch {
      return false;
    }
  }

  async createUser(input: Omit<UserRecord, 'createdAt'>): Promise<UserRecord> {
    const result = await this.pool.query<{
      id: string;
      email: string;
      display_name: string;
      password_hash: string;
      timezone: string;
      created_at: Date;
    }>(
      `INSERT INTO users (id, email, display_name, password_hash, timezone)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, email, display_name, password_hash, timezone, created_at`,
      [
        input.id,
        input.email.toLowerCase(),
        input.displayName,
        input.passwordHash,
        input.timezone,
      ],
    );
    const row = result.rows[0];
    return {
      id: row.id,
      email: row.email,
      displayName: row.display_name,
      passwordHash: row.password_hash,
      timezone: row.timezone,
      createdAt: row.created_at.toISOString(),
    };
  }

  async findUserByEmail(email: string): Promise<UserRecord | null> {
    const result = await this.pool.query<{
      id: string;
      email: string;
      display_name: string;
      password_hash: string;
      timezone: string;
      created_at: Date;
    }>(
      `SELECT id, email, display_name, password_hash, timezone, created_at
       FROM users WHERE email = $1`,
      [email.toLowerCase()],
    );
    const row = result.rows[0];
    if (!row) return null;
    return {
      id: row.id,
      email: row.email,
      displayName: row.display_name,
      passwordHash: row.password_hash,
      timezone: row.timezone,
      createdAt: row.created_at.toISOString(),
    };
  }

  async findUserById(id: string): Promise<UserRecord | null> {
    const result = await this.pool.query<{
      id: string;
      email: string;
      display_name: string;
      password_hash: string;
      timezone: string;
      created_at: Date;
    }>(
      `SELECT id, email, display_name, password_hash, timezone, created_at
       FROM users WHERE id = $1`,
      [id],
    );
    const row = result.rows[0];
    if (!row) return null;
    return {
      id: row.id,
      email: row.email,
      displayName: row.display_name,
      passwordHash: row.password_hash,
      timezone: row.timezone,
      createdAt: row.created_at.toISOString(),
    };
  }

  async listLessons(): Promise<LessonRecord[]> {
    const result = await this.pool.query<{
      id: string;
      track_slug: string;
      title: string;
      description: string;
      order_index: number;
      difficulty: number;
      bpm: number;
      payload_json: Record<string, unknown>;
    }>(
      `SELECT id, track_slug, title, description, order_index, difficulty, bpm, payload_json
       FROM lessons ORDER BY order_index ASC`,
    );
    return result.rows.map((row) => ({
      id: row.id,
      trackSlug: row.track_slug,
      title: row.title,
      description: row.description,
      orderIndex: row.order_index,
      difficulty: row.difficulty,
      bpm: row.bpm,
      payloadJson: row.payload_json,
    }));
  }

  async getLessonById(id: string): Promise<LessonRecord | null> {
    const result = await this.pool.query<{
      id: string;
      track_slug: string;
      title: string;
      description: string;
      order_index: number;
      difficulty: number;
      bpm: number;
      payload_json: Record<string, unknown>;
    }>(
      `SELECT id, track_slug, title, description, order_index, difficulty, bpm, payload_json
       FROM lessons WHERE id = $1`,
      [id],
    );
    const row = result.rows[0];
    if (!row) return null;
    return {
      id: row.id,
      trackSlug: row.track_slug,
      title: row.title,
      description: row.description,
      orderIndex: row.order_index,
      difficulty: row.difficulty,
      bpm: row.bpm,
      payloadJson: row.payload_json,
    };
  }

  async upsertPracticeEvents(
    userId: string,
    events: PracticeEventInput[],
  ): Promise<SyncEventsResult> {
    const acceptedIds: string[] = [];
    const duplicateIds: string[] = [];
    const client = await this.pool.connect();

    try {
      await client.query('BEGIN');
      for (const event of events) {
        const res = await client.query(
          `INSERT INTO practice_events (id, user_id, lesson_id, event_type, payload_json, client_timestamp)
           VALUES ($1, $2, $3, $4, $5::jsonb, $6::timestamptz)
           ON CONFLICT (id) DO NOTHING
           RETURNING id`,
          [
            event.id,
            userId,
            event.lessonId ?? null,
            event.eventType,
            JSON.stringify(event.payload),
            event.clientTimestamp,
          ],
        );
        if (res.rowCount && res.rowCount > 0) {
          acceptedIds.push(event.id);
        } else {
          duplicateIds.push(event.id);
        }
      }
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }

    return {
      acceptedIds,
      duplicateIds,
      serverTimestamp: new Date().toISOString(),
    };
  }

  async listUserPracticeEvents(userId: string): Promise<PracticeEventInput[]> {
    const result = await this.pool.query<{
      id: string;
      lesson_id: string | null;
      event_type: string;
      payload_json: Record<string, unknown>;
      client_timestamp: Date;
    }>(
      `SELECT id, lesson_id, event_type, payload_json, client_timestamp
       FROM practice_events WHERE user_id = $1
       ORDER BY client_timestamp ASC`,
      [userId],
    );
    return result.rows.map((row) => ({
      id: row.id,
      lessonId: row.lesson_id,
      eventType: row.event_type,
      payload: row.payload_json,
      clientTimestamp: row.client_timestamp.toISOString(),
    }));
  }

  async close(): Promise<void> {
    await this.pool.end();
  }
}
