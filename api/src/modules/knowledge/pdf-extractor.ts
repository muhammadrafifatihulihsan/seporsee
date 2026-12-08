import { createHash } from 'node:crypto';
import * as pdfjs from 'pdfjs-dist/legacy/build/pdf.mjs';

export const MAX_PDF_BYTES = 25 * 1024 * 1024;
export const MAX_PDF_PAGES = 200;
const MIN_READABLE_CHARS = 20;
const CHUNK_SIZE = 700;
const CHUNK_OVERLAP = 100;

export interface ExtractedPdfPage {
  readonly pageNumber: number;
  readonly readable: boolean;
  readonly text: string;
  readonly charCount: number;
}

export interface ExtractedPdfChunk {
  readonly pageNumber: number;
  readonly chunkIndex: number;
  readonly citationKey: string;
  readonly content: string;
}

export interface ExtractedPdfDocument {
  readonly sha256: Buffer;
  readonly sha256Hex: string;
  readonly pageCount: number;
  readonly readablePageCount: number;
  readonly pages: readonly ExtractedPdfPage[];
  readonly chunks: readonly ExtractedPdfChunk[];
}

export function chunkPageText(
  slug: string,
  versionLabel: string,
  pageNumber: number,
  text: string,
): ExtractedPdfChunk[] {
  const normalized = text.replace(/\s+/gu, ' ').trim();
  if (normalized.length < MIN_READABLE_CHARS) return [];
  const chunks: ExtractedPdfChunk[] = [];
  let start = 0;
  let index = 0;
  while (start < normalized.length) {
    let end = Math.min(start + CHUNK_SIZE, normalized.length);
    if (end < normalized.length) {
      const space = normalized.lastIndexOf(' ', end);
      if (space > start + 200) end = space;
    }
    const content = normalized.slice(start, end).trim();
    if (content.length > 0) {
      chunks.push({
        pageNumber,
        chunkIndex: index,
        citationKey: `${slug}:${versionLabel}:p${pageNumber}:c${index}`,
        content,
      });
      index += 1;
    }
    if (end >= normalized.length) break;
    start = Math.max(end - CHUNK_OVERLAP, start + 1);
  }
  return chunks;
}

/**
 * Mengekstrak teks PDF per halaman dengan `pdfjs-dist` tanpa eksekusi skrip maupun font sistem.
 * Seluruh teks yang diekstrak diperlakukan sebagai data tak terpercaya untuk peninjauan.
 */
export async function extractPdfDocument(
  buffer: Buffer,
  slug: string,
  versionLabel: string,
): Promise<ExtractedPdfDocument> {
  if (buffer.length === 0 || buffer.length > MAX_PDF_BYTES) {
    throw new Error('PDF size exceeds allowed bounds');
  }
  if (buffer.subarray(0, 5).toString('latin1') !== '%PDF-') {
    throw new Error('File does not start with a PDF header');
  }

  const sha256 = createHash('sha256').update(buffer).digest();
  const loadingTask = pdfjs.getDocument({
    data: new Uint8Array(buffer),
    useSystemFonts: false,
    verbosity: 0,
  });

  try {
    const doc = await loadingTask.promise;
    if (doc.numPages < 1 || doc.numPages > MAX_PDF_PAGES) {
      throw new Error(`PDF page count out of bounds (${doc.numPages})`);
    }
    const pages: ExtractedPdfPage[] = [];
    const chunks: ExtractedPdfChunk[] = [];
    let readablePageCount = 0;

    for (let pageNumber = 1; pageNumber <= doc.numPages; pageNumber++) {
      const page = await doc.getPage(pageNumber);
      const content = await page.getTextContent();
      const text = content.items
        .map((item) => ('str' in item && typeof item.str === 'string' ? item.str : ''))
        .join(' ')
        .replace(/\s+/gu, ' ')
        .trim();
      const readable = text.length >= MIN_READABLE_CHARS;
      if (readable) {
        readablePageCount += 1;
        chunks.push(...chunkPageText(slug, versionLabel, pageNumber, text));
      }
      pages.push({ pageNumber, readable, text, charCount: text.length });
    }

    return {
      sha256,
      sha256Hex: sha256.toString('hex'),
      pageCount: doc.numPages,
      readablePageCount,
      pages,
      chunks,
    };
  } finally {
    await loadingTask.destroy();
  }
}
