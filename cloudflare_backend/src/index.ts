import {
  generateOtpCode,
  hashOtp,
  hashPassword,
  signJwt,
  verifyJwt,
  verifyOtp,
  verifyPassword,
} from './auth';
import {
  Env,
  LedgerEntryRow,
  OtpRow,
  PartyRow,
  PlanKind,
  PublicUser,
  ShopRow,
  UserRow,
} from './types';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

const FREE_PLAN_LIMITS = {
  maxParties: 100,
  maxEntries: 1000,
};

const PRO_PLAN_LIMITS = {
  maxParties: 100000,
  maxEntries: 1000000,
};

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json',
      ...CORS_HEADERS,
    },
  });
}

function errorJson(message: string, status = 400): Response {
  return json({ error: message }, status);
}

async function readBody<T>(request: Request): Promise<T | null> {
  try {
    return (await request.json()) as T;
  } catch {
    return null;
  }
}

function escapeHtml(input: string): string {
  return input
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

let schemaChecked = false;

async function ensureUserSchema(db: D1Database): Promise<void> {
  if (schemaChecked) return;
  const info = await db.prepare('PRAGMA table_info(users)').all<{ name: string }>();
  const cols = new Set((info.results || []).map((r) => r.name));
  const alters: string[] = [];
  if (!cols.has('shop_name')) {
    alters.push("ALTER TABLE users ADD COLUMN shop_name TEXT NOT NULL DEFAULT 'My Store'");
  }
  if (!cols.has('phone')) {
    alters.push("ALTER TABLE users ADD COLUMN phone TEXT NOT NULL DEFAULT ''");
  }
  if (!cols.has('upi_id')) {
    alters.push("ALTER TABLE users ADD COLUMN upi_id TEXT NOT NULL DEFAULT ''");
  }
  if (!cols.has('pin_hash')) {
    alters.push("ALTER TABLE users ADD COLUMN pin_hash TEXT NOT NULL DEFAULT ''");
  }
  if (!cols.has('preferred_lang')) {
    alters.push("ALTER TABLE users ADD COLUMN preferred_lang TEXT NOT NULL DEFAULT ''");
  }
  for (const sql of alters) {
    await db.prepare(sql).run();
  }
  const entryInfo = await db
      .prepare('PRAGMA table_info(ledger_entries)')
      .all<{ name: string }>();
  const entryCols = new Set((entryInfo.results || []).map((r) => r.name));
  if (!entryCols.has('bill_photo_base64')) {
    await db
      .prepare(
        "ALTER TABLE ledger_entries ADD COLUMN bill_photo_base64 TEXT NOT NULL DEFAULT ''"
      )
      .run();
  }
  schemaChecked = true;
}

function toPublicUser(u: UserRow): PublicUser {
  const nowIso = new Date().toISOString();
  const activePro =
    u.plan === 'pro' && (!u.plan_expires_at || u.plan_expires_at > nowIso);
  return {
    id: u.id,
    name: u.name,
    shopName: u.shop_name || 'My Store',
    phone: u.phone || '',
    upiId: u.upi_id || '',
    hasPin: Boolean(u.pin_hash && u.pin_hash.length > 0),
    preferredLang: (['en', 'ml', 'ta', 'hi'].includes(u.preferred_lang || '')
      ? u.preferred_lang
      : '') as PublicUser['preferredLang'],
    email: u.email,
    plan: activePro ? 'pro' : 'free',
    planExpiresAt: u.plan_expires_at,
    createdAt: u.created_at,
  };
}

function limitsForPlan(plan: PlanKind) {
  return plan === 'pro' ? PRO_PLAN_LIMITS : FREE_PLAN_LIMITS;
}

async function sendOtpEmail(
  env: Env,
  toEmail: string,
  name: string,
  otp: string,
  purpose: 'signup' | 'reset'
): Promise<{ ok: boolean; error?: string }> {
  if (!env.RESEND_API_KEY || !env.RESEND_FROM) {
    return { ok: false, error: 'Email sender secrets are not configured.' };
  }
  const subject =
    purpose === 'signup'
      ? 'PattuBook — Verify your email'
      : 'PattuBook — Password Reset Code';
  const headline =
    purpose === 'signup' ? 'Verify your email' : 'Reset your password';
  const html = `
    <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; max-width:460px; margin:auto; padding:24px; border:1px solid #e2e8f0; border-radius:16px;">
      <h2 style="margin:0 0 8px; color:#059669;">PattuBook</h2>
      <p style="margin:0 0 14px; color:#334155;">Hi ${escapeHtml(name)},</p>
      <p style="margin:0 0 12px; color:#475569;">Use this 6-digit code to ${escapeHtml(headline.toLowerCase())}:</p>
      <div style="font-size:28px; font-weight:800; letter-spacing:6px; padding:14px 18px; background:#ecfdf5; color:#047857; border-radius:12px; text-align:center; margin-bottom:14px;">
        ${escapeHtml(otp)}
      </div>
      <p style="margin:0; font-size:12px; color:#94a3b8;">Expires in 15 minutes. PattuBook by SMVENTURE.</p>
    </div>
  `;
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${env.RESEND_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: env.RESEND_FROM,
      to: [toEmail],
      subject,
      html,
    }),
  });
  if (!res.ok) {
    try {
      const errBody = (await res.json()) as { message?: string };
      return {
        ok: false,
        error: errBody?.message || `Email provider error (${res.status})`,
      };
    } catch {
      return { ok: false, error: `Email provider error (${res.status})` };
    }
  }
  return { ok: true };
}

async function requireUser(
  request: Request,
  env: Env
): Promise<UserRow | null> {
  const authHeader = request.headers.get('Authorization') || '';
  if (!authHeader.startsWith('Bearer ')) return null;
  const token = authHeader.slice(7).trim();
  if (!token) return null;
  const payload = await verifyJwt(token, env.JWT_SECRET);
  if (!payload) return null;
  const user = await env.DB.prepare('SELECT * FROM users WHERE id = ?')
    .bind(payload.sub)
    .first<UserRow>();
  return user ?? null;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const path = url.pathname;

    try {
      if (path === '/api/health' && request.method === 'GET') {
        return json({ ok: true, service: 'pattubook-api' });
      }

      await ensureUserSchema(env.DB);

      // ---------------------------------------------------------------------
      // Auth Routes (Optional Cloud Backup & Sync)
      // ---------------------------------------------------------------------
      if (path === '/api/auth/send-signup-otp' && request.method === 'POST') {
        const body = await readBody<{ name?: string; email?: string }>(request);
        const name = (body?.name || '').trim();
        const email = (body?.email || '').trim().toLowerCase();
        if (!name || !email.includes('@')) {
          return errorJson('Enter a valid name and email address.');
        }

        const existing = await env.DB.prepare(
          'SELECT id FROM users WHERE email = ?'
        )
          .bind(email)
          .first();
        if (existing) {
          return errorJson('An account with this email already exists.', 409);
        }

        const otp = generateOtpCode();
        const otpHash = await hashOtp(email, otp, env.JWT_SECRET);
        const now = new Date();
        const expiresAt = new Date(now.getTime() + 15 * 60_000).toISOString();
        const id = crypto.randomUUID();

        await env.DB.prepare(
          'INSERT INTO signup_verifications (id, email, otp_hash, expires_at, attempts, created_at) VALUES (?, ?, ?, ?, 0, ?)'
        )
          .bind(id, email, otpHash, expiresAt, now.toISOString())
          .run();

        const sent = await sendOtpEmail(env, email, name, otp, 'signup');
        if (!sent.ok) {
          return errorJson(
            sent.error || 'Could not send verification email.',
            500
          );
        }
        return json({ ok: true, message: 'Verification code sent to email.' });
      }

      if (path === '/api/auth/register' && request.method === 'POST') {
        const body = await readBody<{
          name?: string;
          shopName?: string;
          phone?: string;
          upiId?: string;
          email?: string;
          password?: string;
          pin?: string;
          otp?: string;
        }>(request);
        const name = (body?.name || '').trim();
        const shopName = (body?.shopName || '').trim() || 'My Store';
        const phone = (body?.phone || '').trim();
        const upiId = (body?.upiId || '').trim();
        const email = (body?.email || '').trim().toLowerCase();
        const password = body?.password || '';
        const pin = (body?.pin || '').trim();
        const otp = (body?.otp || '').trim();

        if (!name || !email.includes('@') || password.length < 6 || otp.length !== 6) {
          return errorJson(
            'Merchant name, valid email, password (6+ chars), and 6-digit OTP are required.'
          );
        }
        if (pin.length > 0 && !/^\d{4}$/.test(pin)) {
          return errorJson('Quick login PIN must be exactly 4 digits.');
        }

        const existing = await env.DB.prepare(
          'SELECT id FROM users WHERE email = ?'
        )
          .bind(email)
          .first();
        if (existing) {
          return errorJson('An account with this email already exists.', 409);
        }

        const verRow = await env.DB.prepare(
          'SELECT * FROM signup_verifications WHERE email = ? AND used_at IS NULL ORDER BY created_at DESC LIMIT 1'
        )
          .bind(email)
          .first<OtpRow>();

        if (!verRow || verRow.expires_at < new Date().toISOString()) {
          return errorJson('Verification code expired or not found.', 400);
        }
        if (verRow.attempts >= 5) {
          return errorJson('Too many invalid attempts. Request a new code.', 429);
        }

        const validOtp = await verifyOtp(
          email,
          otp,
          verRow.otp_hash,
          env.JWT_SECRET
        );
        if (!validOtp) {
          await env.DB.prepare(
            'UPDATE signup_verifications SET attempts = attempts + 1 WHERE id = ?'
          )
            .bind(verRow.id)
            .run();
          return errorJson('Invalid verification code.', 400);
        }

        const nowIso = new Date().toISOString();
        const userId = crypto.randomUUID();
        const passwordHash = await hashPassword(password);
        const pinHash = pin.length === 4 ? await hashPassword(pin) : '';

        await env.DB.batch([
          env.DB.prepare(
            'UPDATE signup_verifications SET used_at = ? WHERE id = ?'
          ).bind(nowIso, verRow.id),
          env.DB.prepare(
            `INSERT INTO users (id, name, shop_name, phone, upi_id, email, password_hash, pin_hash, plan, created_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
          ).bind(
            userId,
            name,
            shopName,
            phone,
            upiId,
            email,
            passwordHash,
            pinHash,
            'free',
            nowIso
          ),
          env.DB.prepare(
            `INSERT INTO shops (user_id, shop_name, phone, upi_id, updated_at)
             VALUES (?, ?, ?, ?, ?)`
          ).bind(userId, shopName, phone, upiId, nowIso),
        ]);

        const userRow: UserRow = {
          id: userId,
          name,
          shop_name: shopName,
          phone,
          upi_id: upiId,
          email,
          password_hash: passwordHash,
          pin_hash: pinHash,
          plan: 'free',
          plan_expires_at: null,
          created_at: nowIso,
        };
        const token = await signJwt(
          { id: userId, email, name },
          env.JWT_SECRET
        );
        return json(
          {
            token,
            user: toPublicUser(userRow),
            shop: { shopName, phone, upiId },
            limits: limitsForPlan('free'),
          },
          201
        );
      }

      if (path === '/api/auth/login' && request.method === 'POST') {
        const body = await readBody<{
          email?: string;
          password?: string;
          pin?: string;
        }>(request);
        const email = (body?.email || '').trim().toLowerCase();
        const password = body?.password || '';
        const pin = (body?.pin || '').trim();

        const user = await env.DB.prepare('SELECT * FROM users WHERE email = ?')
          .bind(email)
          .first<UserRow>();
        if (!user) {
          return errorJson('Invalid email, password, or PIN.', 401);
        }

        let verified = false;
        if (pin.length > 0) {
          if (!/^\d{4}$/.test(pin) || !user.pin_hash) {
            return errorJson('Invalid 4-digit PIN for this account.', 401);
          }
          verified = await verifyPassword(pin, user.pin_hash);
        } else {
          verified = await verifyPassword(password, user.password_hash);
        }

        if (!verified) {
          return errorJson(
            pin.length > 0
              ? 'Invalid email or 4-digit PIN.'
              : 'Invalid email or password.',
            401
          );
        }

        const shop = await env.DB.prepare('SELECT * FROM shops WHERE user_id = ?')
          .bind(user.id)
          .first<ShopRow>();
        const publicUser = toPublicUser(user);
        const token = await signJwt(
          { id: user.id, email: user.email, name: user.name },
          env.JWT_SECRET
        );
        return json({
          token,
          user: publicUser,
          shop: shop
            ? {
                shopName: shop.shop_name,
                phone: shop.phone,
                upiId: shop.upi_id,
              }
            : {
                shopName: publicUser.shopName,
                phone: publicUser.phone,
                upiId: publicUser.upiId,
              },
          limits: limitsForPlan(publicUser.plan),
        });
      }

      if (path === '/api/auth/forgot-password' && request.method === 'POST') {
        const body = await readBody<{ email?: string }>(request);
        const email = (body?.email || '').trim().toLowerCase();
        const user = await env.DB.prepare('SELECT * FROM users WHERE email = ?')
          .bind(email)
          .first<UserRow>();
        if (user) {
          const otp = generateOtpCode();
          const otpHash = await hashOtp(email, otp, env.JWT_SECRET);
          const now = new Date();
          const expiresAt = new Date(now.getTime() + 15 * 60_000).toISOString();
          await env.DB.prepare(
            'INSERT INTO password_resets (id, user_id, email, otp_hash, expires_at, attempts, created_at) VALUES (?, ?, ?, ?, ?, 0, ?)'
          )
            .bind(
              crypto.randomUUID(),
              user.id,
              email,
              otpHash,
              expiresAt,
              now.toISOString()
            )
            .run();
          await sendOtpEmail(env, email, user.name, otp, 'reset');
        }
        return json({
          ok: true,
          message: 'If this email is registered, a reset code has been sent.',
        });
      }

      if (path === '/api/auth/reset-password' && request.method === 'POST') {
        const body = await readBody<{
          email?: string;
          otp?: string;
          newPassword?: string;
        }>(request);
        const email = (body?.email || '').trim().toLowerCase();
        const otp = (body?.otp || '').trim();
        const newPassword = body?.newPassword || '';
        if (!email || otp.length !== 6 || newPassword.length < 6) {
          return errorJson(
            'Email, 6-digit code, and new password (6+ chars) are required.'
          );
        }

        const row = await env.DB.prepare(
          'SELECT * FROM password_resets WHERE email = ? AND used_at IS NULL ORDER BY created_at DESC LIMIT 1'
        )
          .bind(email)
          .first<OtpRow>();

        if (!row || row.expires_at < new Date().toISOString()) {
          return errorJson('Reset code expired or not found.', 400);
        }
        if (row.attempts >= 5) {
          return errorJson('Too many invalid attempts. Request a new code.', 429);
        }
        if (!(await verifyOtp(email, otp, row.otp_hash, env.JWT_SECRET))) {
          await env.DB.prepare(
            'UPDATE password_resets SET attempts = attempts + 1 WHERE id = ?'
          )
            .bind(row.id)
            .run();
          return errorJson('Invalid reset code.', 400);
        }

        const nowIso = new Date().toISOString();
        const newHash = await hashPassword(newPassword);
        await env.DB.batch([
          env.DB.prepare(
            'UPDATE password_resets SET used_at = ? WHERE id = ?'
          ).bind(nowIso, row.id),
          env.DB.prepare(
            'UPDATE users SET password_hash = ? WHERE email = ?'
          ).bind(newHash, email),
        ]);
        return json({ ok: true, message: 'Password updated successfully.' });
      }

      // ---------------------------------------------------------------------
      // Authenticated Routes (Plan + Cloud Sync)
      // ---------------------------------------------------------------------
      const user = await requireUser(request, env);
      if (!user) {
        return errorJson('Unauthorized. Please sign in.', 401);
      }
      const publicUser = toPublicUser(user);
      const limits = limitsForPlan(publicUser.plan);

      if (path === '/api/auth/me' && request.method === 'GET') {
        return json({ user: publicUser, limits });
      }

      if (path === '/api/auth/language' && request.method === 'PUT') {
        const body = await readBody<{ lang?: string }>(request);
        const lang = (body?.lang || '').trim().toLowerCase();
        if (!['en', 'ml', 'ta', 'hi'].includes(lang)) {
          return errorJson('Supported languages: en, ml, ta, hi.');
        }
        await env.DB.prepare('UPDATE users SET preferred_lang = ? WHERE id = ?')
          .bind(lang, user.id)
          .run();
        const updatedUser = toPublicUser({ ...user, preferred_lang: lang });
        return json({ ok: true, preferredLang: lang, user: updatedUser });
      }

      if (path === '/api/auth/account' && request.method === 'DELETE') {
        await env.DB.prepare('DELETE FROM users WHERE id = ?')
          .bind(user.id)
          .run();
        return json({ ok: true });
      }

      if (path === '/api/plan' && request.method === 'GET') {
        const pCount = await env.DB.prepare(
          'SELECT COUNT(*) AS cnt FROM parties WHERE user_id = ? AND deleted_at IS NULL'
        )
          .bind(user.id)
          .first<{ cnt: number }>();
        const eCount = await env.DB.prepare(
          'SELECT COUNT(*) AS cnt FROM ledger_entries WHERE user_id = ? AND deleted_at IS NULL'
        )
          .bind(user.id)
          .first<{ cnt: number }>();
        return json({
          plan: publicUser.plan,
          planExpiresAt: publicUser.planExpiresAt,
          limits,
          usage: {
            parties: pCount?.cnt ?? 0,
            entries: eCount?.cnt ?? 0,
          },
        });
      }

      if (path === '/api/sync/pull' && request.method === 'GET') {
        const shop = await env.DB.prepare(
          'SELECT * FROM shops WHERE user_id = ?'
        )
          .bind(user.id)
          .first<ShopRow>();
        const partiesRes = await env.DB.prepare(
          'SELECT * FROM parties WHERE user_id = ? AND deleted_at IS NULL ORDER BY created_at DESC'
        )
          .bind(user.id)
          .all<PartyRow>();
        const entriesRes = await env.DB.prepare(
          'SELECT * FROM ledger_entries WHERE user_id = ? AND deleted_at IS NULL ORDER BY created_at DESC'
        )
          .bind(user.id)
          .all<LedgerEntryRow>();

        return json({
          user: publicUser,
          limits,
          serverTime: new Date().toISOString(),
          shop: shop
            ? {
                shopName: shop.shop_name,
                phone: shop.phone,
                upiId: shop.upi_id,
              }
            : null,
          customers: (partiesRes.results || []).map((p) => ({
            id: p.id,
            partyType: p.party_type,
            name: p.name,
            phone: p.phone,
            note: p.note,
            dueType: p.due_type,
            dueDay: p.due_day,
            createdAt: p.created_at,
          })),
          entries: (entriesRes.results || []).map((e) => ({
            id: e.id,
            customerId: e.party_id,
            type: e.entry_type,
            amountPaise: e.amount_paise,
            itemDetails: e.item_details,
            qtyNote: e.qty_note,
            paymentMode: e.payment_mode,
            billPhotoBase64: e.bill_photo_base64 || '',
            createdAt: e.created_at,
          })),
        });
      }

      if (path === '/api/sync/push' && request.method === 'POST') {
        const body = await readBody<{
          shop?: { shopName?: string; phone?: string; upiId?: string };
          customers?: Array<{
            id: string;
            partyType?: string;
            name: string;
            phone?: string;
            note?: string;
            dueType?: string;
            dueDay?: number;
            createdAt?: string;
          }>;
          entries?: Array<{
            id: string;
            customerId: string;
            type: string;
            amountPaise: number;
            itemDetails?: string;
            qtyNote?: string;
            paymentMode?: string;
            billPhotoBase64?: string;
            createdAt?: string;
          }>;
          replaceAll?: boolean;
        }>(request);

        if (!body) {
          return errorJson('Invalid sync payload.');
        }

        const parties = body.customers || [];
        const entries = body.entries || [];

        if (
          parties.length > limits.maxParties ||
          entries.length > limits.maxEntries
        ) {
          return json(
            {
              error: `Cloud Free limit reached (${limits.maxParties} parties / ${limits.maxEntries} entries). Upgrade to Pro for unlimited cloud backup.`,
              code: 'PLAN_LIMIT_EXCEEDED',
              plan: publicUser.plan,
              limits,
            },
            402
          );
        }

        const nowIso = new Date().toISOString();
        const stmts: D1PreparedStatement[] = [];

        if (body.shop) {
          stmts.push(
            env.DB.prepare(
              `INSERT INTO shops (user_id, shop_name, phone, upi_id, updated_at)
               VALUES (?, ?, ?, ?, ?)
               ON CONFLICT(user_id) DO UPDATE SET
                 shop_name = excluded.shop_name,
                 phone = excluded.phone,
                 upi_id = excluded.upi_id,
                 updated_at = excluded.updated_at`
            ).bind(
              user.id,
              (body.shop.shopName || 'My Store').trim(),
              (body.shop.phone || '').trim(),
              (body.shop.upiId || '').trim(),
              nowIso
            )
          );
        }

        if (body.replaceAll) {
          stmts.push(
            env.DB.prepare(
              'UPDATE parties SET deleted_at = ? WHERE user_id = ? AND deleted_at IS NULL'
            ).bind(nowIso, user.id)
          );
          stmts.push(
            env.DB.prepare(
              'UPDATE ledger_entries SET deleted_at = ? WHERE user_id = ? AND deleted_at IS NULL'
            ).bind(nowIso, user.id)
          );
        }

        for (const p of parties) {
          if (!p.id || !p.name) continue;
          const pType = p.partyType === 'vendor' ? 'vendor' : 'customer';
          const dType =
            p.dueType === 'monthly_day' || p.dueType === 'weekly_day'
              ? p.dueType
              : 'none';
          stmts.push(
            env.DB.prepare(
              `INSERT INTO parties (id, user_id, party_type, name, phone, note, due_type, due_day, created_at, updated_at, deleted_at)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
               ON CONFLICT(user_id, id) DO UPDATE SET
                 party_type = excluded.party_type,
                 name = excluded.name,
                 phone = excluded.phone,
                 note = excluded.note,
                 due_type = excluded.due_type,
                 due_day = excluded.due_day,
                 updated_at = excluded.updated_at,
                 deleted_at = NULL`
            ).bind(
              p.id,
              user.id,
              pType,
              p.name.trim(),
              (p.phone || '').trim(),
              (p.note || '').trim(),
              dType,
              Number.isFinite(p.dueDay) ? Number(p.dueDay) : 7,
              p.createdAt || nowIso,
              nowIso
            )
          );
        }

        for (const e of entries) {
          if (!e.id || !e.customerId) continue;
          const eType = e.type === 'payment' ? 'payment' : 'credit';
          const photo =
            typeof e.billPhotoBase64 === 'string' && e.billPhotoBase64.length <= 650000
              ? e.billPhotoBase64
              : '';
          stmts.push(
            env.DB.prepare(
              `INSERT INTO ledger_entries (id, user_id, party_id, entry_type, amount_paise, item_details, qty_note, payment_mode, bill_photo_base64, created_at, updated_at, deleted_at)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
               ON CONFLICT(user_id, id) DO UPDATE SET
                 party_id = excluded.party_id,
                 entry_type = excluded.entry_type,
                 amount_paise = excluded.amount_paise,
                 item_details = excluded.item_details,
                 qty_note = excluded.qty_note,
                 payment_mode = excluded.payment_mode,
                 bill_photo_base64 = excluded.bill_photo_base64,
                 created_at = excluded.created_at,
                 updated_at = excluded.updated_at,
                 deleted_at = NULL`
            ).bind(
              e.id,
              user.id,
              e.customerId,
              eType,
              Math.max(0, Math.round(e.amountPaise || 0)),
              (e.itemDetails || '').trim(),
              (e.qtyNote || '').trim(),
              eType === 'payment' ? (e.paymentMode || '').trim() : '',
              photo,
              e.createdAt || nowIso,
              nowIso
            )
          );
        }

        // Execute in chunks of 50 statements for D1 batch safety
        for (let i = 0; i < stmts.length; i += 50) {
          await env.DB.batch(stmts.slice(i, i + 50));
        }

        return json({
          ok: true,
          syncedParties: parties.length,
          syncedEntries: entries.length,
          plan: publicUser.plan,
          limits,
          serverTime: nowIso,
        });
      }

      return errorJson('Not found', 404);
    } catch (err) {
      return errorJson(
        err instanceof Error ? err.message : 'Internal server error',
        500
      );
    }
  },
};
