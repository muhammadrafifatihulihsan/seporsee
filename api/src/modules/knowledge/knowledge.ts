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

export interface KnowledgePassage {
  readonly chunkId: string;
  readonly citationKey: string;
  readonly documentSlug: string;
  readonly documentTitle: string;
  readonly publisher: string;
  readonly versionLabel: string;
  readonly pageNumber: number;
  readonly excerpt: string;
}

/**
 * Menerima PDF internal ke status `in_review` dengan provenance halaman dan potongan pencarian.
 * Dokumen tidak pernah otomatis terbit sebelum peninjauan manusia.
 */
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

    for (const page of extracted.pages) {
      await client.query(
        `INSERT INTO seporsee.knowledge_pages
           (version_id, page_number, readable, extracted_text, char_count)
         VALUES ($1, $2, $3, $4, $5)`,
        [versionId, page.pageNumber, page.readable, page.text, page.charCount],
      );
    }
    for (const chunk of extracted.chunks) {
      await client.query(
        `INSERT INTO seporsee.knowledge_chunks
           (id, version_id, page_number, chunk_index, citation_key, content)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        [
          randomUUID(),
          versionId,
          chunk.pageNumber,
          chunk.chunkIndex,
          chunk.citationKey,
          chunk.content,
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

/**
 * Menerbitkan versi dokumen setelah peninjauan. Menolak dokumen tanpa halaman terbaca, atau
 * dengan halaman tak terbaca kecuali peninjau secara eksplisit menyetujui `allowPartialPages`.
 */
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
      status: string;
    }>(
      `SELECT document_id, page_count, readable_page_count, status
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

/** Hanya mencari potongan dari versi berstatus `published` agar sumber draf/dicabut tidak dikutip. */
export async function searchPublishedKnowledge(
  pool: Pick<Pool, 'query'>,
  query: string,
  limit = 5,
): Promise<KnowledgePassage[]> {
  const cleaned = query.trim();
  if (!cleaned) return [];
  const bounded = Math.min(Math.max(limit, 1), 15);
  const terms = cleaned
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s]+/gu, ' ')
    .split(/\s+/u)
    .filter((word) => word.length >= 3);
  const orQuery = terms.slice(0, 8).join(' | ');

  const { rows } = await pool.query<KnowledgePassage>(
    `WITH q AS (
       SELECT CASE WHEN $2 <> '' THEN to_tsquery('simple', $2) ELSE plainto_tsquery('simple', $1) END AS tsq
     )
     SELECT chunk.id AS "chunkId", chunk.citation_key AS "citationKey",
       doc.slug AS "documentSlug", doc.title AS "documentTitle",
       doc.publisher, ver.version_label AS "versionLabel",
       chunk.page_number AS "pageNumber", chunk.content AS excerpt
     FROM seporsee.knowledge_chunks AS chunk
     JOIN seporsee.knowledge_versions AS ver ON ver.id = chunk.version_id
     JOIN seporsee.knowledge_documents AS doc ON doc.id = ver.document_id
     CROSS JOIN q
     WHERE ver.status = 'published' AND chunk.search_vector @@ q.tsq
     ORDER BY ts_rank_cd(chunk.search_vector, q.tsq) DESC, chunk.page_number ASC, chunk.chunk_index ASC
     LIMIT $3`,
    [cleaned, orQuery, bounded],
  );
  return rows;
}
