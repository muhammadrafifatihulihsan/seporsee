import { createHash } from 'node:crypto';
import type { Client } from 'pg';

import { hashPassword } from '../modules/auth/password-policy.ts';
import { calculateLabel, type LabelInput } from '../modules/scans/label-nutrition.ts';

export const DEMO_ACCOUNT_ID = '00000000-0000-4000-8000-000000000001';
export const DEMO_ACCOUNT_EMAIL = 'demo@seporsee.local';
export const DEMO_ACCOUNT_PASSWORD = 'seporsee-demo-akun-2026';

const DEMO_SCAN_ID = '00000000-0000-4000-8000-000000000010';
const DEMO_ENTRY_ID = '00000000-0000-4000-8000-000000000020';
const DEMO_SAVE_ID = '00000000-0000-4000-8000-000000000021';
const DEMO_CONVERSATION_ID = '00000000-0000-4000-8000-000000000030';
const DEMO_USER_MSG_ID = '00000000-0000-4000-8000-000000000031';
const DEMO_ASSISTANT_MSG_ID = '00000000-0000-4000-8000-000000000032';

const DEMO_LABEL: LabelInput = {
  productName: 'Susu Kedelai Rendah Gula',
  basis: 'serving',
  servingSize: { amount: '250', unit: 'ml' },
  consumedServings: '1',
  nutrients: {
    energyKcal: '140',
    carbohydrateG: '12',
    sugarG: '6',
    proteinG: '7',
    fatG: '5',
    fibreG: '2',
    sodiumMg: '95',
  },
};

/**
 * Menanam akun demo terverifikasi beserta 1 contoh scan, 1 entri jurnal, dan 1 percakapan asisten.
 * Idempoten (ON CONFLICT DO NOTHING) dan otomatis dilewati pada mode produksi.
 */
export async function seedDemoAccount(client: Client, mode: string): Promise<boolean> {
  if (mode === 'production') {
    console.info('Skipped demo seed account because NODE_ENV=production');
    return false;
  }

  const passwordHash = await hashPassword(DEMO_ACCOUNT_PASSWORD);
  await client.query(
    `INSERT INTO seporsee.accounts (
       id, email, nickname, password_hash, email_verified_at,
       focuses, allergies, explanation_style, show_home_summary, onboarding_step
     )
     VALUES (
       $1, $2, 'Rafi Demo', $3, clock_timestamp(),
       ARRAY['daily-nutrition', 'compare-labels'],
       '{"status":"none"}'::jsonb,
       'concise', true, 4
     )
     ON CONFLICT (email_key) DO NOTHING`,
    [DEMO_ACCOUNT_ID, DEMO_ACCOUNT_EMAIL, passwordHash],
  );

  const accountRes = await client.query<{ id: string }>(
    'SELECT id FROM seporsee.accounts WHERE email_key = lower($1::text)',
    [DEMO_ACCOUNT_EMAIL],
  );
  const accountId = accountRes.rows[0]?.id;
  if (!accountId) return false;

  await client.query(
    `INSERT INTO seporsee.account_legal_consents (account_id, kind, version, accepted_at)
     VALUES
       ($1, 'terms', 'fixture-terms-current', clock_timestamp()),
       ($1, 'privacy', 'fixture-privacy-current', clock_timestamp())
     ON CONFLICT (account_id, kind, version) DO NOTHING`,
    [accountId],
  );

  const calc = calculateLabel(DEMO_LABEL);
  if (!calc) throw new Error('Demo label nutrition calculation failed');

  await client.query(
    `INSERT INTO seporsee.scans (id, account_id, kind, current_revision)
     VALUES ($1, $2, 'label', 2)
     ON CONFLICT (id) DO NOTHING`,
    [DEMO_SCAN_ID, accountId],
  );
  await client.query(
    `INSERT INTO seporsee.scan_revisions (scan_id, revision, label, result)
     VALUES ($1, 1, $2, NULL), ($1, 2, $2, $3)
     ON CONFLICT (scan_id, revision) DO NOTHING`,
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
       clock_timestamp(), clock_timestamp(), clock_timestamp() + INTERVAL '10 days',
       nextval('seporsee.journal_change_seq')
     )
     ON CONFLICT (account_id, save_id) DO NOTHING`,
    [DEMO_ENTRY_ID, accountId, DEMO_SAVE_ID, requestDigest, DEMO_SCAN_ID],
  );

  await client.query(
    `INSERT INTO seporsee.assistant_conversations (id, account_id, mode, title, journal_entry_id)
     VALUES ($1, $2, 'consultation', 'Tips Sarapan Seimbang', $3)
     ON CONFLICT (id) DO NOTHING`,
    [DEMO_CONVERSATION_ID, accountId, DEMO_ENTRY_ID],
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
