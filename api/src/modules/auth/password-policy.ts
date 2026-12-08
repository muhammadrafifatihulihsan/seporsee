import { createHash } from 'node:crypto';
import { hash } from '@node-rs/argon2';

import { compromisedPasswordDigests } from './compromised-password-digests.ts';

export const passwordMinLength = 15;
export const passwordMaxLength = 128;
export const passwordUnicodePattern = '^[^\\uD800-\\uDFFF]*$';

/** Menghasilkan hash Argon2id sesuai kebijakan minimum OWASP/NIST yang disyaratkan constraint database. */
export function hashPassword(password: string) {
  // Database menolak hash yang tidak memakai Argon2id.
  return hash(password, { memoryCost: 19_456, timeCost: 2, parallelism: 1 });
}

/** Memeriksa apakah kata sandi termasuk dalam snapshot kebocoran NCSC memakai digest SHA-256 NFC lokal. */
export function isCompromisedPassword(password: string): boolean {
  // Normalisasi hanya untuk pencocokan daftar, agar sandi tersimpan tetap memakai input asli.
  const digest = createHash('sha256').update(password.normalize('NFC')).digest('hex');
  return compromisedPasswordDigests.has(digest);
}
