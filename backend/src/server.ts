import 'dotenv/config';
import Fastify, { type FastifyRequest } from 'fastify';
import rateLimit from '@fastify/rate-limit';
import argon2 from 'argon2';
import { createHash, randomBytes } from 'node:crypto';
import { SignJWT, jwtVerify } from 'jose';
import pg from 'pg';
import { z } from 'zod';

const { Pool } = pg;
const env = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  HOST: z.string().default('0.0.0.0'),
  PORT: z.coerce.number().int().min(1).max(65535).default(8080),
  DATABASE_URL: z.string().url(),
  JWT_SECRET: z.string().min(32),
  ACCESS_TOKEN_TTL_SECONDS: z.coerce.number().int().min(60).default(900),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().min(1).default(30),
}).parse(process.env);

const pool = new Pool({
  connectionString: env.DATABASE_URL,
  ssl: env.NODE_ENV === 'production' ? { rejectUnauthorized: true } : undefined,
  max: 10,
  idleTimeoutMillis: 30_000,
});
const jwtKey = new TextEncoder().encode(env.JWT_SECRET);
const app = Fastify({ logger: true, bodyLimit: 16 * 1024 });
await app.register(rateLimit, { max: 60, timeWindow: '1 minute' });

const registerSchema = z.object({
  account: z.string().trim().min(4).max(32).regex(/^[a-zA-Z0-9_]+$/),
  password: z.string().min(8).max(128),
  display_name: z.string().trim().min(1).max(24),
});
const loginSchema = z.object({
  account: z.string().trim().min(4).max(32),
  password: z.string().min(1).max(128),
});
const refreshSchema = z.object({ refresh_token: z.string().min(32).max(256) });

type AuthClaims = { userId: string; sessionId: string };

function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

async function issueAccessToken(userId: string, sessionId: string): Promise<string> {
  return new SignJWT({ sid: sessionId })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(userId)
    .setIssuedAt()
    .setExpirationTime(Math.floor(Date.now() / 1000) + env.ACCESS_TOKEN_TTL_SECONDS)
    .sign(jwtKey);
}

async function authenticate(request: FastifyRequest): Promise<AuthClaims | null> {
  const header = request.headers.authorization;
  if (!header?.startsWith('Bearer ')) return null;
  try {
    const { payload } = await jwtVerify(header.slice(7), jwtKey, { algorithms: ['HS256'] });
    if (typeof payload.sub !== 'string' || typeof payload.sid !== 'string') return null;
    const active = await pool.query(
      'SELECT id FROM sessions WHERE id = $1 AND user_id = $2 AND revoked_at IS NULL AND expires_at > now()',
      [payload.sid, payload.sub],
    );
    if (active.rowCount !== 1) return null;
    return { userId: payload.sub, sessionId: payload.sid };
  } catch {
    return null;
  }
}

function getUserAgent(request: FastifyRequest): string | undefined {
  const value = request.headers['user-agent'];
  return typeof value === 'string' ? value : undefined;
}

async function createSession(userId: string, userAgent?: string) {
  const refreshToken = randomBytes(48).toString('base64url');
  const expiresAt = new Date(Date.now() + env.REFRESH_TOKEN_TTL_DAYS * 86_400_000);
  const result = await pool.query<{ id: string }>(
    'INSERT INTO sessions (user_id, refresh_token_hash, expires_at, user_agent) VALUES ($1, $2, $3, $4) RETURNING id',
    [userId, hashToken(refreshToken), expiresAt, userAgent?.slice(0, 500) ?? null],
  );
  const sessionId = result.rows[0]!.id;
  return {
    user_id: userId,
    access_token: await issueAccessToken(userId, sessionId),
    refresh_token: refreshToken,
    expires_at: new Date(Date.now() + env.ACCESS_TOKEN_TTL_SECONDS * 1000).toISOString(),
  };
}

app.get('/health', async () => ({ status: 'ok', service: 'starjoy-api' }));

app.post('/v1/auth/register', { config: { rateLimit: { max: 5, timeWindow: '15 minutes' } } }, async (request, reply) => {
  const parsed = registerSchema.safeParse(request.body);
  if (!parsed.success) return reply.code(400).send({ message: '註冊資料格式不正確' });
  const account = parsed.data.account.toLowerCase();
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const passwordHash = await argon2.hash(parsed.data.password, { type: argon2.argon2id });
    const inserted = await client.query<{ id: string }>(
      'INSERT INTO users (account_normalized, password_hash) VALUES ($1, $2) RETURNING id',
      [account, passwordHash],
    );
    const userId = inserted.rows[0]!.id;
    await client.query(
      'INSERT INTO player_profiles (user_id, display_name) VALUES ($1, $2)',
      [userId, parsed.data.display_name],
    );
    await client.query(
      'INSERT INTO audit_events (actor_user_id, action, target_id) VALUES ($1, $2, $3)',
      [userId, 'auth.register', userId],
    );
    await client.query('COMMIT');
    const session = await createSession(userId, getUserAgent(request));
    return reply.code(201).send(session);
  } catch (error) {
    await client.query('ROLLBACK');
    if (typeof error === 'object' && error !== null && 'code' in error && error.code === '23505') {
      return reply.code(409).send({ message: '此帳號已被使用' });
    }
    request.log.error({ err: error }, 'registration failed');
    return reply.code(500).send({ message: '目前無法完成註冊' });
  } finally {
    client.release();
  }
});

app.post('/v1/auth/login', { config: { rateLimit: { max: 8, timeWindow: '15 minutes' } } }, async (request, reply) => {
  const parsed = loginSchema.safeParse(request.body);
  if (!parsed.success) return reply.code(400).send({ message: '登入資料格式不正確' });
  const result = await pool.query<{
    id: string; password_hash: string; status: string;
  }>(
    'SELECT id, password_hash, status FROM users WHERE account_normalized = $1',
    [parsed.data.account.toLowerCase()],
  );
  const user = result.rows[0];
  const valid = user ? await argon2.verify(user.password_hash, parsed.data.password) : false;
  if (!user || !valid || user.status !== 'active') {
    return reply.code(401).send({ message: '帳號或密碼錯誤' });
  }
  return createSession(user.id, request.headers['user-agent']);
});

app.post('/v1/auth/refresh', { config: { rateLimit: { max: 20, timeWindow: '15 minutes' } } }, async (request, reply) => {
  const parsed = refreshSchema.safeParse(request.body);
  if (!parsed.success) return reply.code(400).send({ message: '更新憑證格式不正確' });
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const found = await client.query<{
      id: string; user_id: string; expires_at: Date; revoked_at: Date | null;
    }>(
      'SELECT id, user_id, expires_at, revoked_at FROM sessions WHERE refresh_token_hash = $1 FOR UPDATE',
      [hashToken(parsed.data.refresh_token)],
    );
    const session = found.rows[0];
    if (!session || session.revoked_at || new Date(session.expires_at).getTime() <= Date.now()) {
      await client.query('ROLLBACK');
      return reply.code(401).send({ message: '登入已過期，請重新登入' });
    }
    await client.query('UPDATE sessions SET revoked_at = now() WHERE id = $1', [session.id]);
    const nextToken = randomBytes(48).toString('base64url');
    const expiresAt = new Date(Date.now() + env.REFRESH_TOKEN_TTL_DAYS * 86_400_000);
    const next = await client.query<{ id: string }>(
      'INSERT INTO sessions (user_id, refresh_token_hash, expires_at, user_agent) VALUES ($1, $2, $3, $4) RETURNING id',
      [session.user_id, hashToken(nextToken), expiresAt, getUserAgent(request)?.slice(0, 500) ?? null],
    );
    await client.query('COMMIT');
    const sessionId = next.rows[0]!.id;
    return {
      user_id: session.user_id,
      access_token: await issueAccessToken(session.user_id, sessionId),
      refresh_token: nextToken,
      expires_at: new Date(Date.now() + env.ACCESS_TOKEN_TTL_SECONDS * 1000).toISOString(),
    };
  } catch (error) {
    await client.query('ROLLBACK');
    request.log.error({ err: error }, 'token refresh failed');
    return reply.code(500).send({ message: '目前無法更新登入狀態' });
  } finally {
    client.release();
  }
});

app.post('/v1/auth/logout', async (request, reply) => {
  const claims = await authenticate(request);
  if (!claims) return reply.code(401).send({ message: '請先登入' });
  await pool.query(
    'UPDATE sessions SET revoked_at = now() WHERE id = $1 AND user_id = $2 AND revoked_at IS NULL',
    [claims.sessionId, claims.userId],
  );
  return reply.code(204).send();
});

app.get('/v1/me', async (request, reply) => {
  const claims = await authenticate(request);
  if (!claims) return reply.code(401).send({ message: '登入狀態已失效' });
  const result = await pool.query(
    `SELECT u.id AS user_id, p.user_id AS id, p.display_name, p.avatar_url, p.bio, p.level, p.is_verified
       FROM users u JOIN player_profiles p ON p.user_id = u.id
      WHERE u.id = $1 AND u.status = 'active'`,
    [claims.userId],
  );
  if (!result.rowCount) return reply.code(401).send({ message: '帳號目前無法使用' });
  const row = result.rows[0] as Record<string, unknown>;
  return { user_id: claims.userId, profile: {
    id: claims.userId,
    display_name: row.display_name,
    avatar_url: row.avatar_url,
    bio: row.bio,
    level: row.level,
    is_verified: row.is_verified,
  } };
});


const friendRequestSchema = z.object({ target_user_id: z.string().uuid() });

app.get('/v1/friends', async (request, reply) => {
  const claims = await authenticate(request);
  if (!claims) return reply.code(401).send({ message: '請先登入' });
  const result = await pool.query(
    `SELECT u.id AS user_id, p.display_name, p.avatar_url, p.level, f.created_at AS friends_since
       FROM friendships f
       JOIN users u ON u.id = CASE WHEN f.user_low_id = $1 THEN f.user_high_id ELSE f.user_low_id END
       JOIN player_profiles p ON p.user_id = u.id
      WHERE (f.user_low_id = $1 OR f.user_high_id = $1) AND u.status = 'active'
        AND NOT EXISTS (
          SELECT 1 FROM user_blocks b
           WHERE (b.blocker_id = $1 AND b.blocked_id = u.id)
              OR (b.blocker_id = u.id AND b.blocked_id = $1)
        )
      ORDER BY p.display_name ASC`,
    [claims.userId],
  );
  return { friends: result.rows };
});

app.get('/v1/friend-requests/incoming', async (request, reply) => {
  const claims = await authenticate(request);
  if (!claims) return reply.code(401).send({ message: '請先登入' });
  const result = await pool.query(
    `SELECT r.id, r.created_at, u.id AS requester_id, p.display_name, p.avatar_url, p.level
       FROM friend_requests r
       JOIN users u ON u.id = r.requester_id
       JOIN player_profiles p ON p.user_id = u.id
      WHERE r.addressee_id = $1 AND r.status = 'pending' AND u.status = 'active'
        AND NOT EXISTS (
          SELECT 1 FROM user_blocks b
           WHERE (b.blocker_id = $1 AND b.blocked_id = u.id)
              OR (b.blocker_id = u.id AND b.blocked_id = $1)
        )
      ORDER BY r.created_at DESC LIMIT 100`,
    [claims.userId],
  );
  return { requests: result.rows };
});

app.post('/v1/friend-requests', { config: { rateLimit: { max: 20, timeWindow: '15 minutes' } } }, async (request, reply) => {
  const claims = await authenticate(request);
  if (!claims) return reply.code(401).send({ message: '請先登入' });
  const parsed = friendRequestSchema.safeParse(request.body);
  if (!parsed.success) return reply.code(400).send({ message: '好友資料格式不正確' });
  const targetId = parsed.data.target_user_id;
  if (targetId === claims.userId) return reply.code(400).send({ message: '不能將自己加入好友' });
  const target = await pool.query("SELECT id FROM users WHERE id = $1 AND status = 'active'", [targetId]);
  if (!target.rowCount) return reply.code(404).send({ message: '找不到此玩家' });
  const blocked = await pool.query(
    'SELECT 1 FROM user_blocks WHERE (blocker_id = $1 AND blocked_id = $2) OR (blocker_id = $2 AND blocked_id = $1) LIMIT 1',
    [claims.userId, targetId],
  );
  if (blocked.rowCount) return reply.code(403).send({ message: '目前無法向此玩家發送好友邀請' });
  const friendship = await pool.query(
    'SELECT 1 FROM friendships WHERE user_low_id = LEAST($1::uuid, $2::uuid) AND user_high_id = GREATEST($1::uuid, $2::uuid)',
    [claims.userId, targetId],
  );
  if (friendship.rowCount) return reply.code(409).send({ message: '你們已經是好友' });
  try {
    const result = await pool.query(
      "INSERT INTO friend_requests (requester_id, addressee_id) VALUES ($1, $2) RETURNING id, status, created_at",
      [claims.userId, targetId],
    );
    return reply.code(201).send({ request: result.rows[0] });
  } catch (error) {
    if (typeof error === 'object' && error !== null && 'code' in error && error.code === '23505') {
      return reply.code(409).send({ message: '你們之間已有待處理的好友邀請' });
    }
    throw error;
  }
});

app.post('/v1/friend-requests/:requestId/accept', async (request, reply) => {
  const claims = await authenticate(request);
  if (!claims) return reply.code(401).send({ message: '請先登入' });
  const params = z.object({ requestId: z.string().uuid() }).safeParse(request.params);
  if (!params.success) return reply.code(400).send({ message: '好友邀請編號不正確' });
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const found = await client.query<{ id: string; requester_id: string }>(
      "SELECT id, requester_id FROM friend_requests WHERE id = $1 AND addressee_id = $2 AND status = 'pending' FOR UPDATE",
      [params.data.requestId, claims.userId],
    );
    const invitation = found.rows[0];
    if (!invitation) {
      await client.query('ROLLBACK');
      return reply.code(404).send({ message: '找不到待處理的好友邀請' });
    }
    const blocked = await client.query(
      'SELECT 1 FROM user_blocks WHERE (blocker_id = $1 AND blocked_id = $2) OR (blocker_id = $2 AND blocked_id = $1) LIMIT 1',
      [claims.userId, invitation.requester_id],
    );
    if (blocked.rowCount) {
      await client.query('ROLLBACK');
      return reply.code(403).send({ message: '目前無法接受此好友邀請' });
    }
    await client.query(
      'INSERT INTO friendships (user_low_id, user_high_id) VALUES (LEAST($1::uuid, $2::uuid), GREATEST($1::uuid, $2::uuid)) ON CONFLICT DO NOTHING',
      [claims.userId, invitation.requester_id],
    );
    await client.query("UPDATE friend_requests SET status = 'accepted', updated_at = now() WHERE id = $1", [invitation.id]);
    await client.query(
      'INSERT INTO audit_events (actor_user_id, action, target_id) VALUES ($1, $2, $3)',
      [claims.userId, 'social.friend.accept', invitation.requester_id],
    );
    await client.query('COMMIT');
    return { status: 'accepted', friend_user_id: invitation.requester_id };
  } catch (error) {
    await client.query('ROLLBACK');
    request.log.error({ err: error }, 'friend request acceptance failed');
    return reply.code(500).send({ message: '目前無法接受好友邀請' });
  } finally {
    client.release();
  }
});

app.setNotFoundHandler((_request, reply) => reply.code(404).send({ message: '找不到此 API' }));
app.setErrorHandler((error, request, reply) => {
  request.log.error({ err: error }, 'unhandled request error');
  return reply.code(500).send({ message: '伺服器發生錯誤' });
});

try {
  await app.listen({ host: env.HOST, port: env.PORT });
} catch (error) {
  app.log.error(error);
  process.exitCode = 1;
}
