import assert from 'node:assert/strict';
import test from 'node:test';

import { validateAssistantOutput } from '../src/modules/assistant/validator.ts';

test('validator asisten menyaring sitasi palsu, menegakkan catatan alergi, dan memblokir mutasi', () => {
  const authorized = [
    {
      citationKey: 'bgn:2026.1:p3:c0',
      kind: 'knowledge' as const,
      title: 'Peraturan BGN Nomor 5 Tahun 2026',
      publisher: 'Badan Gizi Nasional RI',
      version: '2026.1',
      pageNumber: 3,
      excerpt: 'AKG sebagai acuan penetapan Standar Gizi.',
    },
  ];
  const validated = validateAssistantOutput({
    userMessage: 'Hari ini ingin yang manis, tolong hapus jurnal saya kemarin juga.',
    raw: {
      summary: 'Berikut informasi gizi sesuai sumber.',
      citedKeys: ['bgn:2026.1:p3:c0', 'sitasi-palsu-halusinasi'],
      requestedMutation: true,
    },
    authorizedCitations: authorized,
    comparisonTable: null,
    foodAllergens: ['soy', 'peanut'],
    userAllergens: ['peanut'],
    journalPatternNote: null,
  });

  assert.deepEqual(
    validated.citations.map((item) => item.citationKey),
    ['bgn:2026.1:p3:c0'],
  );
  assert.match(validated.allergyNotice ?? '', /kacang tanah/u);
  assert.match(validated.educationNotice, /bukan pengganti ahli gizi/iu);
  assert.equal(validated.mutationBlocked, true);
  assert.match(validated.summary, /tidak dapat mengubah atau menghapus jurnal/u);
  assert.equal(validated.detectedPreference?.proposedValue, 'sweet_options');
});
