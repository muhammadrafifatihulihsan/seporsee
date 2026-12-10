import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { extractPdfDocument } from './pdf-extractor.ts';

export interface KnowledgeIntakeInput {
  readonly slug: string;
  readonly title: string;
  readonly publisher: string;
  readonly versionLabel: string;
  readonly pdfBuffer: Buffer;
  readonly referenceUrl?: string | undefined;
  readonly licenseNote?: string | undefined;
  readonly language?: string | undefined;
}

/** Menerima PDF internal ke status `in_review` dengan provenance halaman dan potongan pencarian. */
export async function intakePdfDocument(pool: Pool, input: KnowledgeIntakeInput) {
  const extracted = await extractPdfDocument(input.pdfBuffer, input.slug, input.versionLabel);
  return inTransaction(pool, async (client) => {
    const existingDoc = await client.query<{ id: string }>(
      'SELECT id FROM seporsee.knowledge_documents WHERE slug = $1',
      [input.slug],
    );
    let documentId = existingDoc.rows[0]?.id;
    if (!documentId) {
      documentId = randomUUID();
      await client.query(
        `INSERT INTO seporsee.knowledge_documents
           (id, slug, title, publisher, reference_url, license_note, language)
         VALUES ($1, $2, $3, $4, $5, $6, $7)`,
        [
          documentId,
          input.slug,
          input.title.trim(),
          input.publisher.trim(),
          input.referenceUrl ?? null,
          input.licenseNote ?? null,
          input.language ?? 'id',
        ],
      );
    }

    const versionId = randomUUID();
    await client.query(
      `INSERT INTO seporsee.knowledge_versions
         (id, document_id, version_label, sha256, page_count, readable_page_count, status)
       VALUES ($1, $2, $3, $4, $5, $6, 'in_review')`,
      [
        versionId,
        documentId,
        input.versionLabel,
        extracted.sha256,
        extracted.pageCount,
        extracted.readablePageCount,
      ],
    );
    if (extracted.pages.length > 0) {
      await client.query(
        `INSERT INTO seporsee.knowledge_pages
           (version_id, page_number, readable, extracted_text, char_count)
         SELECT $1, page_number, readable, extracted_text, char_count
         FROM unnest($2::int[], $3::boolean[], $4::text[], $5::int[])
           AS t(page_number, readable, extracted_text, char_count)`,
        [
          versionId,
          extracted.pages.map((p) => p.pageNumber),
          extracted.pages.map((p) => p.readable),
          extracted.pages.map((p) => p.text),
          extracted.pages.map((p) => p.charCount),
        ],
      );
    }
    if (extracted.chunks.length > 0) {
      await client.query(
        `INSERT INTO seporsee.knowledge_chunks
           (id, version_id, page_number, chunk_index, citation_key, content)
         SELECT id, $1, page_number, chunk_index, citation_key, content
         FROM unnest($2::uuid[], $3::int[], $4::int[], $5::text[], $6::text[])
           AS t(id, page_number, chunk_index, citation_key, content)`,
        [
          versionId,
          extracted.chunks.map(() => randomUUID()),
          extracted.chunks.map((c) => c.pageNumber),
          extracted.chunks.map((c) => c.chunkIndex),
          extracted.chunks.map((c) => c.citationKey),
          extracted.chunks.map((c) => c.content),
        ],
      );
    }

    return {
      documentId,
      versionId,
      status: 'in_review' as const,
      sha256Hex: extracted.sha256Hex,
      pageCount: extracted.pageCount,
      readablePageCount: extracted.readablePageCount,
      chunkCount: extracted.chunks.length,
    };
  });
}

export async function publishKnowledgeVersion(
  pool: Pool,
  versionId: string,
  reviewNotes: string,
  options?: { readonly allowPartialPages?: boolean },
) {
  return inTransaction(pool, async (client) => {
    const target = await client.query<{
      document_id: string;
      page_count: number;
      readable_page_count: number;
    }>(
      `SELECT document_id, page_count, readable_page_count
       FROM seporsee.knowledge_versions WHERE id = $1 FOR UPDATE`,
      [versionId],
    );
    const row = target.rows[0];
    if (!row) return { ok: false, reason: 'NOT_FOUND' } as const;
    if (row.readable_page_count === 0) return { ok: false, reason: 'UNREADABLE' } as const;
    if (row.readable_page_count < row.page_count && !options?.allowPartialPages) {
      return { ok: false, reason: 'PARTIAL_PAGES' } as const;
    }

    await client.query(
      `UPDATE seporsee.knowledge_versions
       SET status = 'revoked', revoked_at = clock_timestamp()
       WHERE document_id = $1 AND status = 'published' AND id <> $2`,
      [row.document_id, versionId],
    );
    await client.query(
      `UPDATE seporsee.knowledge_versions
       SET status = 'published', review_notes = $2, reviewed_at = clock_timestamp(),
         published_at = clock_timestamp(), revoked_at = NULL
       WHERE id = $1`,
      [versionId, reviewNotes.trim()],
    );
    return { ok: true, versionId, documentId: row.document_id } as const;
  });
}

export async function revokeKnowledgeVersion(pool: Pool, versionId: string, reason: string) {
  const result = await pool.query(
    `UPDATE seporsee.knowledge_versions
     SET status = 'revoked', review_notes = $2, revoked_at = clock_timestamp()
     WHERE id = $1 AND status <> 'revoked'`,
    [versionId, reason.trim()],
  );
  return result.rowCount === 1;
}

export async function rollbackKnowledgeVersion(
  pool: Pool,
  documentId: string,
  targetVersionId: string,
  reason: string,
) {
  return inTransaction(pool, async (client) => {
    const check = await client.query<{ readable_page_count: number }>(
      `SELECT readable_page_count FROM seporsee.knowledge_versions
       WHERE id = $1 AND document_id = $2 FOR UPDATE`,
      [targetVersionId, documentId],
    );
    if (!check.rows[0] || check.rows[0].readable_page_count === 0) return false;
    await client.query(
      `UPDATE seporsee.knowledge_versions
       SET status = 'revoked', revoked_at = clock_timestamp()
       WHERE document_id = $1 AND status = 'published' AND id <> $2`,
      [documentId, targetVersionId],
    );
    await client.query(
      `UPDATE seporsee.knowledge_versions
       SET status = 'published', review_notes = $2, published_at = clock_timestamp(),
         revoked_at = NULL
       WHERE id = $1`,
      [targetVersionId, reason.trim()],
    );
    return true;
  });
}
