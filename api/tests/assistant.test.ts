import assert from 'node:assert/strict';
import test from 'node:test';

import { loadDeepSeekConfig } from '../src/config/http.ts';
import {
  type AssistantProviderInput,
  createDeepSeekAssistantProvider,
} from '../src/modules/assistant/provider.ts';
import { publicFoodQuery } from '../src/modules/assistant/public-food-search.ts';
import { validateAssistantOutput } from '../src/modules/assistant/validator.ts';

const assistantInput: AssistantProviderInput = {
  mode: 'consultation',
  message: 'Ada rekomendasi resep ayam?',
  account: {
    explanationStyle: 'concise',
    focuses: [],
    reportedAllergens: ['alergen pribadi'],
    confirmedPreferences: [],
  },
  reference: null,
  comparisonTable: null,
  journalPattern: {
    hasSufficientEvidence: true,
    entryCount14d: 3,
    sweetEntryCount14d: 3,
    summary: 'Kebiasaan jurnal privat',
  },
  citations: [],
};

const config = {
  apiKey: 'key-fixture',
  baseUrl: 'https://deepseek.example',
  chatModel: 'deepseek-flash',
  visionModel: 'vision-fixture',
};

test('konfigurasi resmi mengganti nama model lama tanpa mengubah pilihan gateway', () => {
  const env = {
    DEEPSEEK_API_KEY: 'key-fixture',
    DEEPSEEK_VISION_MODEL: 'deepseek-chat',
    DEEPSEEK_CHAT_MODEL: 'deepseek-chat',
  };
  const official = loadDeepSeekConfig(env);
  assert.equal(official?.visionModel, 'deepseek-flash');
  assert.equal(official?.chatModel, 'deepseek-flash');
  const gateway = loadDeepSeekConfig({ ...env, DEEPSEEK_BASE_URL: 'https://gateway.example' });
  assert.equal(gateway?.visionModel, 'deepseek-chat');
});

test('pencarian resep mempertahankan bahan utama dan cita rasa tanpa membocorkan data pribadi', () => {
  assert.equal(
    publicFoodQuery(
      'aku mau makan daging tapi pengen yg gurih2 gitu, rekomendasi makanan nya apa yak',
    ),
    'ide resep masakan Indonesia daging gurih',
  );
  assert.equal(
    publicFoodQuery('rekomendasi menu daging sapi gurih berkuah buat makan siang'),
    'ide resep masakan Indonesia daging sapi gurih berkuah',
  );
});

test('pencarian resep membatasi kueri publik dan membedakan sumber web', async () => {
  assert.equal(publicFoodQuery('Berapa protein pada tempe?'), undefined);
  const provider = createDeepSeekAssistantProvider(config, async (endpoint, init) => {
    const body = JSON.parse(String(init?.body));
    if (String(endpoint).endsWith('/v1/tools/search')) {
      assert.deepEqual(body, {
        query: 'ide resep masakan Indonesia ayam',
        count: 3,
        need_content: false,
      });
      return Response.json({
        results: [
          { title: 'Ayam kukus', snippet: 'Ide masakan.', url: 'https://resep.example/ayam' },
          { title: 'Link tidak tepercaya', snippet: 'Abaikan.', url: 'javascript:alert(1)' },
        ],
      });
    }
    assert.ok(String(init?.body).includes('Kebiasaan jurnal privat'));
    assert.ok(String(init?.body).includes('Ayam kukus'));
    return Response.json({
      choices: [
        {
          message: {
            content: JSON.stringify({ summary: 'Coba ayam kukus.', citedKeys: ['web:1'] }),
          },
        },
      ],
    });
  });
  const result = await provider(assistantInput);
  assert.equal(result.output.summary, 'Coba ayam kukus.');
  assert.deepEqual(
    result.webCitations?.map(({ kind, url }) => ({ kind, url })),
    [{ kind: 'web', url: 'https://resep.example/ayam' }],
  );
});

test('perbandingan dua foto menggunakan model visi dan tidak membuka pencarian web', async () => {
  const imageUrls = ['data:image/jpeg;base64,YQ==', 'data:image/jpeg;base64,Yg=='];
  const provider = createDeepSeekAssistantProvider(config, async (endpoint, init) => {
    assert.equal(String(endpoint), 'https://deepseek.example/chat/completions');
    const body = JSON.parse(String(init?.body));
    assert.equal(body.model, 'vision-fixture');
    assert.deepEqual(
      body.messages.at(-1).content.slice(1),
      imageUrls.map((url) => ({
        type: 'image_url',
        image_url: { url },
      })),
    );
    return Response.json({
      choices: [
        { message: { content: JSON.stringify({ summary: 'Dua produk berbeda.', citedKeys: [] }) } },
      ],
    });
  });
  const result = await provider({
    ...assistantInput,
    mode: 'comparison',
    photoComparison: { kind: 'product', imageUrls },
  });
  assert.equal(result.output.summary, 'Dua produk berbeda.');
});

test('jawaban yang mencapai batas token diulang tanpa membuang konteks atau format', async () => {
  const prior = `${'A'.repeat(700)} Menu terakhir adalah pepes tahu.`;
  const budgets: number[] = [];
  const provider = createDeepSeekAssistantProvider(config, async (_endpoint, init) => {
    const body = JSON.parse(String(init?.body));
    assert.equal(body.messages[1].content, prior);
    budgets.push(body.max_tokens);
    return Response.json({
      choices: [
        {
          finish_reason: budgets.length === 1 ? 'length' : 'stop',
          message: {
            content: JSON.stringify({
              summary:
                budgets.length === 1
                  ? 'Kalau mau menu yang lebih'
                  : 'Coba **pepes tahu** 🙂\n\n- Tambahkan sayur.',
              citedKeys: [],
            }),
          },
        },
      ],
    });
  });
  const result = await provider({
    ...assistantInput,
    message: 'Yang tadi bisa ditambah apa?',
    recentHistory: [{ role: 'user', content: prior }],
  });
  assert.equal(budgets.length, 2);
  const [firstBudget, retryBudget] = budgets;
  assert.ok(firstBudget !== undefined && retryBudget !== undefined && retryBudget > firstBudget);
  assert.equal(result.output.summary, 'Coba **pepes tahu** 🙂\n\n- Tambahkan sayur.');
});

test('riwayat asisten diformat sebagai JSON dan degenerasi spasi kosong pulih otomatis', async () => {
  const seenBodies: Array<Record<string, unknown>> = [];
  const provider = createDeepSeekAssistantProvider(config, async (_endpoint, init) => {
    const body = JSON.parse(String(init?.body)) as Record<string, unknown>;
    seenBodies.push(body);
    if (seenBodies.length === 1) {
      return Response.json({
        choices: [{ finish_reason: 'length', message: { content: '   \n\n   ' } }],
      });
    }
    return Response.json({
      choices: [
        {
          finish_reason: 'stop',
          message: { content: 'Kalau 2 botol sehari, sekitar 280 kkal masih lebih wajar.' },
        },
      ],
    });
  });

  const result = await provider({
    ...assistantInput,
    message: 'Kalau 2 botol aja gimana?',
    recentHistory: [
      { role: 'user', content: '30 botol sehari oke ga?' },
      { role: 'assistant', content: '30 botol terlalu tinggi.' },
    ],
  });

  assert.equal(seenBodies.length, 2);
  const firstMessages = seenBodies[0]?.messages as Array<{ role: string; content: string }>;
  assert.equal(
    firstMessages[2]?.content,
    JSON.stringify({ summary: '30 botol terlalu tinggi.', citedKeys: [] }),
  );
  assert.deepEqual(seenBodies[0]?.response_format, { type: 'json_object' });
  assert.equal(seenBodies[1]?.response_format, undefined);
  assert.equal(result.output.summary, 'Kalau 2 botol sehari, sekitar 280 kkal masih lebih wajar.');
});

test('balasan rusak yang tetap gagal berakhir sebagai galat yang bisa dicoba ulang', async () => {
  let calls = 0;
  const provider = createDeepSeekAssistantProvider(config, async () => {
    calls++;
    return Response.json({ choices: [{ finish_reason: 'stop', message: { content: 'null' } }] });
  });
  await assert.rejects(
    provider({ ...assistantInput, message: 'Bagaimana dengan yang kedua?' }),
    /incomplete assistant reply/iu,
  );
  assert.equal(calls, 2);
});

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
