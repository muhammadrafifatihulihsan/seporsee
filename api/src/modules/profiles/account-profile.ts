import type { Pool } from 'pg';

import { hashSessionToken } from '../auth/sessions.ts';

export const focusChoices = [
  'daily-nutrition',
  'compare-labels',
  'local-foods',
  'daily-journal',
] as const;
export const knownAllergens = [
  'peanut',
  'shellfish',
  'milk',
  'egg',
  'fish',
  'soy',
  'wheat',
] as const;
export const explanationStyles = ['unset', 'concise', 'detailed'] as const;

type Allergies =
  | { readonly status: 'unanswered' | 'none' }
  | {
      readonly status: 'reported';
      readonly known: readonly string[];
      readonly custom: readonly string[];
    };

export interface PreferencesUpdate {
  readonly focuses?: readonly string[];
  readonly allergies?: Allergies;
  readonly explanationStyle?: (typeof explanationStyles)[number];
  readonly showHomeSummary?: boolean;
  readonly onboardingStep?: 1 | 2 | 3 | 4;
}

interface ProfileRow {
  readonly accountId: string;
  readonly email: string;
  readonly nickname: string;
  readonly emailVerifiedAt: Date;
  readonly focuses: readonly string[];
  readonly allergies: Allergies;
  readonly explanationStyle: (typeof explanationStyles)[number];
  readonly showHomeSummary: boolean;
  readonly onboardingStep: 1 | 2 | 3 | 4;
  readonly hasPassword: boolean;
  readonly googleLinked: boolean;
}

const selectedFields = `account.id AS "accountId", account.email, account.nickname,
  account.email_verified_at AS "emailVerifiedAt", account.focuses, account.allergies,
  account.explanation_style AS "explanationStyle", account.show_home_summary AS "showHomeSummary",
  account.onboarding_step AS "onboardingStep",
  (account.password_hash IS NOT NULL) AS "hasPassword",
  EXISTS (
    SELECT 1 FROM seporsee.auth_provider_identities AS identity
    WHERE identity.account_id = account.id AND identity.provider = 'google'
  ) AS "googleLinked"`;

const activeOwner = `session.account_id = account.id AND session.access_digest = $1
  AND session.revoked_at IS NULL AND session.access_expires_at > clock_timestamp()`;

/** Menormalisasi daftar alergi kustom (trim + NFC) dan menolak duplikat atau status `reported` tanpa isi. */
export function normalizePreferences(input: PreferencesUpdate): PreferencesUpdate | undefined {
  const allergies = input.allergies;
  if (allergies?.status !== 'reported') return input;
  const custom = allergies.custom.map((item) => item.trim().normalize('NFC'));
  if (!allergies.known.length && !custom.length) return undefined;
  if (new Set(custom.map((item) => item.toLowerCase())).size !== custom.length) return undefined;
  return { ...input, allergies: { ...allergies, custom } };
}

/** Membaca profil dan preferensi milik pemilik access token aktif tanpa mengizinkan pemilihan akun lewat klien. */
export async function getAccountProfile(pool: Pool, token: string) {
  const { rows } = await pool.query<ProfileRow>(
    `SELECT ${selectedFields} FROM seporsee.accounts AS account
     JOIN seporsee.auth_sessions AS session ON ${activeOwner}`,
    [hashSessionToken(token)],
  );
  return rows[0];
}

/** Memperbarui nama panggilan (trimmed) milik pemilik sesi aktif. */
export async function updateNickname(pool: Pool, token: string, nickname: string) {
  const { rows } = await pool.query<ProfileRow>(
    `UPDATE seporsee.accounts AS account SET nickname = $2
     FROM seporsee.auth_sessions AS session WHERE ${activeOwner}
     RETURNING ${selectedFields}`,
    [hashSessionToken(token), nickname.trim()],
  );
  return rows[0];
}

/** Memperbarui preferensi fokus, alergi, gaya penjelasan, visibilitas beranda, dan kemajuan onboarding secara parsial. */
export async function updateAccountPreferences(
  pool: Pool,
  token: string,
  input: PreferencesUpdate,
) {
  const { rows } = await pool.query<ProfileRow>(
    `UPDATE seporsee.accounts AS account SET
       focuses = COALESCE($2::text[], account.focuses),
       allergies = COALESCE($3::jsonb, account.allergies),
       explanation_style = COALESCE($4::text, account.explanation_style),
       show_home_summary = COALESCE($5::boolean, account.show_home_summary),
       onboarding_step = GREATEST(account.onboarding_step, $6::smallint)
     FROM seporsee.auth_sessions AS session WHERE ${activeOwner}
     RETURNING ${selectedFields}`,
    [
      hashSessionToken(token),
      input.focuses ?? null,
      input.allergies ?? null,
      input.explanationStyle ?? null,
      input.showHomeSummary ?? null,
      input.onboardingStep ?? null,
    ],
  );
  return rows[0];
}
