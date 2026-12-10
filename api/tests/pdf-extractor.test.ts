import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import test from 'node:test';

import { extractPdfDocument } from '../src/modules/knowledge/pdf-extractor.ts';

/** Membuat PDF sintetis minimal 1-N halaman dengan lapisan teks untuk uji deterministik di CI. */
export function buildSyntheticPdf(pageTexts: readonly string[]): Buffer {
  const objects: string[] = [];
  const pageCount = pageTexts.length;
  const fontObjNum = 3 + pageCount * 2;
  const kids = Array.from({ length: pageCount }, (_, i) => `${3 + i * 2} 0 R`).join(' ');
  objects.push('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');
  objects.push(`2 0 obj\n<< /Type /Pages /Kids [${kids}] /Count ${pageCount} >>\nendobj\n`);
  for (let i = 0; i < pageCount; i++) {
    const pageObj = 3 + i * 2;
    const contentObj = pageObj + 1;
    const escaped = (pageTexts[i] ?? '').replace(/[\\()]/gu, (ch) => `\\${ch}`);
    const stream = escaped ? `BT /F1 12 Tf 72 720 Td (${escaped}) Tj ET` : '';
    objects.push(
      `${pageObj} 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 ${fontObjNum} 0 R >> >> /Contents ${contentObj} 0 R >>\nendobj\n`,
    );
    objects.push(
      `${contentObj} 0 obj\n<< /Length ${Buffer.byteLength(stream, 'latin1')} >>\nstream\n${stream}\nendstream\nendobj\n`,
    );
  }
  objects.push(
    `${fontObjNum} 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n`,
  );

  let body = '%PDF-1.4\n';
  const offsets: number[] = [0];
  for (const obj of objects) {
    offsets.push(Buffer.byteLength(body, 'latin1'));
    body += obj;
  }
  const xrefPos = Buffer.byteLength(body, 'latin1');
  body += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (let i = 1; i < offsets.length; i++) {
    body += `${String(offsets[i]).padStart(10, '0')} 00000 n \n`;
  }
  body += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xrefPos}\n%%EOF\n`;
  return Buffer.from(body, 'latin1');
}

test('ekstraktor PDF membaca halaman teks, menandai halaman kosong tak terbaca, dan menolak non-PDF', async () => {
  await assert.rejects(extractPdfDocument(Buffer.from('bukan pdf'), 'uji', 'v1'), /PDF header/u);

  const synthetic = buildSyntheticPdf([
    'Pedoman Gizi Seimbang Indonesia menekankan konsumsi sayur buah protein dan pembatasan natrium.',
    '',
  ]);
  const extracted = await extractPdfDocument(synthetic, 'pedoman-uji', '2026.1');
  assert.equal(extracted.pageCount, 2);
  assert.equal(extracted.readablePageCount, 1);
  assert.equal(extracted.pages[0]?.readable, true);
  assert.equal(extracted.pages[1]?.readable, false);
  assert.equal(extracted.chunks[0]?.citationKey, 'pedoman-uji:2026.1:p1:c0');
  assert.match(extracted.chunks[0]?.content ?? '', /Gizi Seimbang/u);
});

test('ekstraktor PDF membaca seluruh 8 halaman dokumen lokal Peraturan BGN Nomor 5 Tahun 2026', async (t) => {
  const localPath = new URL(
    '../.local/knowledge/incoming/peraturan-bgn-no-5-2026-mbg.pdf',
    import.meta.url,
  );
  if (!existsSync(localPath)) {
    t.skip('Fixture PDF lokal BGN tidak hadir di lingkungan ini');
    return;
  }
  const extracted = await extractPdfDocument(
    readFileSync(localPath),
    'peraturan-bgn-no-5-2026',
    '2026.1',
  );
  assert.equal(
    extracted.sha256Hex,
    '2f16492a6d33c79c0b5d8ee3f3ba442fe98e1671e8e3b11cf6e61981d97b661a',
  );
  assert.equal(extracted.pageCount, 8);
  assert.equal(extracted.readablePageCount, 8);
  assert.ok(extracted.chunks.length >= 12);
  assert.ok(extracted.pages[2]?.text.includes('ANGKA KECUKUPAN GIZI'));
  assert.ok(extracted.pages[4]?.text.includes('terfortifikasi'));
});

test('ekstraktor PDF membaca dokumen lokal Permenkes Nomor 41 Tahun 2014 tentang Pedoman Gizi Seimbang', async (t) => {
  const localPath = new URL(
    '../.local/knowledge/incoming/Permenkes Nomor 41 Tahun 2014.pdf',
    import.meta.url,
  );
  if (!existsSync(localPath)) {
    t.skip('Fixture PDF lokal Permenkes 41/2014 tidak hadir di lingkungan ini');
    return;
  }
  const extracted = await extractPdfDocument(
    readFileSync(localPath),
    'permenkes-41-2014-pgs',
    '2014.1',
  );
  assert.equal(
    extracted.sha256Hex,
    '6b030d76043cb8aacdfacfc406f22c7e1a55270a994f5e356c4672dbeef71b90',
  );
  assert.equal(extracted.pageCount, 96);
  assert.equal(extracted.readablePageCount, 93);
  assert.ok(extracted.chunks.length >= 250);
  assert.ok(extracted.pages[0]?.text.includes('PEDOMAN GIZI SEIMBANG'));
  assert.ok(extracted.pages[49]?.text.includes('Berat badan normal'));
});
