import type { Pool } from 'pg';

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

export interface PublishedKnowledgeDocument {
  readonly documentId: string;
  readonly versionId: string;
  readonly slug: string;
  readonly title: string;
  readonly publisher: string;
  readonly versionLabel: string;
  readonly pageCount: number;
  readonly readablePageCount: number;
  readonly referenceUrl: string | null;
  readonly publishedAt: string;
}

/** Daftar dokumen pengetahuan gizi berstatus `published` yang aktif dirujuk oleh RAG. */
export async function listPublishedKnowledgeDocuments(
  pool: Pick<Pool, 'query'>,
): Promise<PublishedKnowledgeDocument[]> {
  const { rows } = await pool.query<{
    documentId: string;
    versionId: string;
    slug: string;
    title: string;
    publisher: string;
    versionLabel: string;
    pageCount: number;
    readablePageCount: number;
    referenceUrl: string | null;
    publishedAt: Date;
  }>(
    `SELECT doc.id AS "documentId", ver.id AS "versionId", doc.slug, doc.title, doc.publisher,
       ver.version_label AS "versionLabel", ver.page_count AS "pageCount",
       ver.readable_page_count AS "readablePageCount", doc.reference_url AS "referenceUrl",
       ver.published_at AS "publishedAt"
     FROM seporsee.knowledge_versions AS ver
     JOIN seporsee.knowledge_documents AS doc ON doc.id = ver.document_id
     WHERE ver.status = 'published'
     ORDER BY ver.published_at DESC, doc.slug ASC`,
  );
  return rows.map((row) => ({ ...row, publishedAt: row.publishedAt.toISOString() }));
}

const ID_STOPWORDS = new Set([
  'yang',
  'dan',
  'atau',
  'untuk',
  'dari',
  'dengan',
  'pada',
  'dalam',
  'adalah',
  'akan',
  'bisa',
  'dapat',
  'cara',
  'bagaimana',
  'apa',
  'berapa',
  'saya',
  'kita',
  'tidak',
  'lebih',
  'agar',
  'sebagai',
  'oleh',
  'tentang',
  'juga',
  'ini',
  'itu',
]);

/** Hanya mencari potongan dari versi berstatus `published` agar sumber draf/dicabut tidak dikutip. */
export async function searchPublishedKnowledge(
  pool: Pick<Pool, 'query'>,
  query: string,
  limit = 5,
): Promise<KnowledgePassage[]> {
  const cleaned = query.trim();
  if (!cleaned) return [];
  const bounded = Math.min(Math.max(limit, 1), 15);
  const rawTerms = cleaned
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s]+/gu, ' ')
    .split(/\s+/u)
    .filter((word) => word.length >= 3);
  const filtered = rawTerms.filter((word) => !ID_STOPWORDS.has(word));
  const uniqueTerms = [...new Set(filtered.length > 0 ? filtered : rawTerms)];
  const orQuery = uniqueTerms.slice(0, 8).join(' | ');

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
