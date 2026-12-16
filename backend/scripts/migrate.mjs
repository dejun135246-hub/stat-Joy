import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import pg from 'pg';

const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL, ssl: process.env.NODE_ENV === 'production' ? { rejectUnauthorized: true } : undefined });
const client = await pool.connect();
try {
  await client.query('BEGIN');
  const sql = await readFile(new URL('../migrations/001_identity.sql', import.meta.url), 'utf8');
  await client.query(sql);
  await client.query('COMMIT');
  process.stdout.write('StarJoy identity migration applied.\\n');
} catch (error) {
  await client.query('ROLLBACK');
  throw error;
} finally {
  client.release();
  await pool.end();
}
