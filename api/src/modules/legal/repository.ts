import type { Pool } from 'pg';

interface LegalDocument {
  readonly version: string;
  readonly effectiveDate: string;
  readonly title: string;
  readonly body: string;
}

type LegalDocumentKind = 'terms' | 'privacy';

interface LegalDocumentRow extends LegalDocument {
  readonly kind: LegalDocumentKind;
}

/**
 * Mengambil pasangan dokumen legal (`terms` dan `privacy`) terbaru yang sudah berlaku pada hari bisnis `timeZone`.
 * Versi terjadwal di masa depan diabaikan dan mengembalikan `undefined` jika salah satu jenis belum tersedia.
 */
export async function findCurrentLegalDocuments(
  pool: Pick<Pool, 'query'> | undefined,
  timeZone: string,
): Promise<Record<LegalDocumentKind, LegalDocument> | undefined> {
  if (!pool) return undefined;

  // Tanggal berlaku mengikuti hari bisnis agar versi baru tidak tampil lebih awal.
  const { rows } = await pool.query<LegalDocumentRow>(
    `
    SELECT DISTINCT ON (kind)
      kind, version, to_char(effective_on, 'YYYY-MM-DD') AS "effectiveDate", title, body
    FROM seporsee.legal_documents
    WHERE effective_on <= timezone($1::text, CURRENT_TIMESTAMP)::date
    ORDER BY kind, effective_on DESC
  `,
    [timeZone],
  );
  const documents = new Map(rows.map(({ kind, ...document }) => [kind, document]));
  const terms = documents.get('terms');
  const privacy = documents.get('privacy');
  return terms && privacy ? { terms, privacy } : undefined;
}
