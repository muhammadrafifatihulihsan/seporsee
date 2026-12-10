import { createHash } from 'node:crypto';
import type { Client } from 'pg';

import { hashPassword } from '../modules/auth/password-policy.ts';
import { calculateLabel } from '../modules/scans/label-nutrition.ts';
import {
  DEMO_ACCOUNT_EMAIL,
  DEMO_ACCOUNT_ID,
  DEMO_ACCOUNT_PASSWORD,
  DEMO_ACCOUNTS,
  DEMO_LABEL,
} from './seed-demo-accounts.ts';

export { DEMO_ACCOUNT_EMAIL, DEMO_ACCOUNT_ID, DEMO_ACCOUNT_PASSWORD, DEMO_ACCOUNTS };

const DEMO_SCAN_ID = '00000000-0000-4000-8000-000000000010';
const DEMO_ENTRY_ID = '00000000-0000-4000-8000-000000000020';
const DEMO_SAVE_ID = '00000000-0000-4000-8000-000000000021';
const DEMO_CONVERSATION_ID = '00000000-0000-4000-8000-000000000030';
const DEMO_USER_MSG_ID = '00000000-0000-4000-8000-000000000031';
const DEMO_ASSISTANT_MSG_ID = '00000000-0000-4000-8000-000000000032';

/**
 * Menanam 5 akun seed demo terverifikasi beserta contoh scan, entri jurnal, dan percakapan asisten.
 * Idempoten (aman dijalankan berulang kali) dan otomatis dilewati pada mode produksi.
 */
export async function seedDemoAccount(client: Client, mode: string): Promise<boolean> {
  if (mode === 'production') {
    console.info('Skipped demo seed accounts because NODE_ENV=production');
    return false;
  }

  const passwordHash = await hashPassword(DEMO_ACCOUNT_PASSWORD);
  let primaryAccountId: string | undefined;

  for (const spec of DEMO_ACCOUNTS) {
    const { rows } = await client.query<{ id: string }>(
      `INSERT INTO seporsee.accounts (
         id, email, nickname, password_hash, email_verified_at,
         focuses, allergies, explanation_style, show_home_summary, onboarding_step
       )
       VALUES ($1, $2, $3, $4, statement_timestamp(), $5, $6::jsonb, $7, $8, $9)
       ON CONFLICT (email_key) DO UPDATE SET
         password_hash = EXCLUDED.password_hash,
         nickname = EXCLUDED.nickname
       RETURNING id`,
      [
        spec.id,
        spec.email,
        spec.nickname,
        passwordHash,
        spec.focuses,
        JSON.stringify(spec.allergies),
        spec.explanationStyle,
        spec.showHomeSummary,
        spec.onboardingStep,
      ],
    );
    const accountId = rows[0]?.id;
    if (!accountId) continue;
    if (spec.email === DEMO_ACCOUNT_EMAIL) primaryAccountId = accountId;

    await client.query(
      `INSERT INTO seporsee.account_legal_consents (account_id, kind, version, accepted_at)
       VALUES
         ($1, 'terms', 'fixture-terms-current', statement_timestamp()),
         ($1, 'privacy', 'fixture-privacy-current', statement_timestamp())
       ON CONFLICT (account_id, kind, version) DO NOTHING`,
      [accountId],
    );
  }

  if (!primaryAccountId) return false;
  const calc = calculateLabel(DEMO_LABEL);
  if (!calc) throw new Error('Demo label nutrition calculation failed');

  await client.query(
    `INSERT INTO seporsee.scans (id, account_id, kind, current_revision)
     VALUES ($1, $2, 'label', 2) ON CONFLICT (id) DO NOTHING`,
    [DEMO_SCAN_ID, primaryAccountId],
  );
  await client.query(
    `INSERT INTO seporsee.scan_revisions (scan_id, revision, label, result)
     VALUES ($1, 1, $2, NULL), ($1, 2, $2, $3) ON CONFLICT (scan_id, revision) DO NOTHING`,
    [DEMO_SCAN_ID, DEMO_LABEL, calc],
  );
  const requestDigest = createHash('sha256').update(DEMO_SAVE_ID).digest();
  await client.query(
    `INSERT INTO seporsee.journal_entries (
       id, account_id, save_id, request_digest, scan_id, scan_revision, meal_type,
       consumed_at, saved_at, photo_expires_at, change_seq
     )
     VALUES (
       $1, $2, $3, $4, $5, 2, 'breakfast',
       statement_timestamp(), statement_timestamp(), statement_timestamp() + INTERVAL '240 hours',
       nextval('seporsee.journal_change_seq')
     )
     ON CONFLICT (account_id, save_id) DO UPDATE SET
       consumed_at = EXCLUDED.consumed_at,
       removed_at = NULL,
       updated_at = statement_timestamp()`,
    [DEMO_ENTRY_ID, primaryAccountId, DEMO_SAVE_ID, requestDigest, DEMO_SCAN_ID],
  );
  await client.query(
    `INSERT INTO seporsee.assistant_conversations (id, account_id, mode, title, journal_entry_id)
     VALUES ($1, $2, 'consultation', 'Tips Sarapan Seimbang', $3) ON CONFLICT (id) DO NOTHING`,
    [DEMO_CONVERSATION_ID, primaryAccountId, DEMO_ENTRY_ID],
  );
  const demoStructured = {
    summary:
      'Susu Kedelai Rendah Gula (1 sajian, 140 kkal, 7 g protein, 6 g gula) cocok dipadukan dengan karbohidrat kompleks dan serat agar rasa kenyang bertahan lebih lama.',
    comparisonTable: null,
    allergyNotice: null,
    educationNotice: 'Informasi ini bersifat edukasi gizi umum dan bukan pengganti nasihat medis.',
    citations: [],
    journalPatternNote: null,
    preferenceProposal: null,
    mutationBlocked: false,
  };
  await client.query(
    `INSERT INTO seporsee.assistant_messages (id, conversation_id, role, mode, content, structured_response)
     VALUES
       ($1, $3, 'user', 'consultation', 'Apakah sarapan susu kedelai rendah gula sudah cukup seimbang?', NULL),
       ($2, $3, 'assistant', 'consultation', $4, $5)
     ON CONFLICT (id) DO NOTHING`,
    [
      DEMO_USER_MSG_ID,
      DEMO_ASSISTANT_MSG_ID,
      DEMO_CONVERSATION_ID,
      demoStructured.summary,
      demoStructured,
    ],
  );
  return true;
}
