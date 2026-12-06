import { createHash } from 'node:crypto';

import { compromisedPasswordDigests } from './compromised-password-digests.ts';

export const passwordMinLength = 15;
export const passwordMaxLength = 128;

export function isCompromisedPassword(password: string): boolean {
  // Normalisasi hanya untuk pencocokan daftar, agar sandi tersimpan tetap memakai input asli.
  const digest = createHash('sha256').update(password.normalize('NFC')).digest('hex');
  return compromisedPasswordDigests.has(digest);
}
