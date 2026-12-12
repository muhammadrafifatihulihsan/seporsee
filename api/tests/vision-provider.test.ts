import assert from 'node:assert/strict';
import test from 'node:test';
import type { Pool } from 'pg';

import { createLabelVisionProvider } from '../src/modules/scans/label-vision.ts';
import { createDeepSeekVisionProvider } from '../src/modules/scans/vision-provider.ts';

const config = {
  apiKey: 'test-key',
  baseUrl: 'https://vision.example.invalid',
  visionModel: 'vision-test',
  chatModel: 'chat-test',
};

test('vision label memakai gambar dan mempertahankan angka nol tanpa mengisi angka yang hilang', async () => {
  const logs: unknown[] = [];
  const provider = createLabelVisionProvider(config, async (_url, request) => {
    assert.match(String(request?.body), /data:image\/jpeg;base64,pack-photo/u);
    return Response.json({
      choices: [
        {
          finish_reason: 'stop',
          message: {
            content: JSON.stringify({
              basis: 'serving',
              servingAmount: '10',
              servingUnit: 'ml',
              nutrients: { energyKcal: '25', proteinG: 0, sodiumMg: '-5', unexpected: '1' },
              ingredients: 'Air, Gula',
            }),
          },
        },
      ],
    });
  });
  const value = await provider({
    imageBase64: 'pack-photo',
    imageContentType: 'image/jpeg',
    report: (event) => logs.push(event),
  });
  assert.equal(value?.servingUnit, 'ml');
  assert.deepEqual(value?.nutrients, { energyKcal: '25', proteinG: '0' });
  assert.equal(value?.packageServings, null);
  assert.equal(value?.ingredients, 'Air, Gula');
  assert.match(JSON.stringify(logs), /"nutrients":2/u);
  assert.doesNotMatch(JSON.stringify(logs), /pack-photo|Air, Gula/u);
});

test('vision yang terpotong tidak menebak lauk ketika catatan pengguna kosong', async () => {
  const provider = createDeepSeekVisionProvider(config, async () =>
    Response.json({
      choices: [{ finish_reason: 'length', message: { content: '{"candidates":[]}' } }],
    }),
  );
  const pool = {
    query: async () => assert.fail('An empty description must not guess catalog items'),
  } as unknown as Pool;
  const logs: unknown[] = [];
  assert.deepEqual(
    await provider(pool, {
      portionSize: 'medium',
      cookingMethod: 'fried',
      imageBase64: 'test-image',
      imageContentType: 'image/jpeg',
      report: (event) => logs.push(event),
    }),
    [],
  );
  assert.match(JSON.stringify(logs), /"reason":"incomplete"/u);
  assert.doesNotMatch(JSON.stringify(logs), /test-image|test-key/u);
});

test('prediksi menerima rujukan terbit, mencocokkan jenis olahan dan melaporkan jumlahnya', async () => {
  const queryArgs: unknown[][] = [];
  const pool = {
    query: async (sql: string, params: unknown[]) => {
      queryArgs.push(params);
      return sql.includes('knowledge_chunks')
        ? { rows: [{ citationKey: 'example:p1', excerpt: 'Contoh porsi pecel ayam.' }] }
        : { rows: [] };
    },
  } as unknown as Pool;
  const provider = createDeepSeekVisionProvider(config, async (_url, request) => {
    assert.match(String(request?.body), /example:p1.*Contoh porsi pecel ayam/u);
    return Response.json({
      choices: [
        {
          finish_reason: 'stop',
          message: {
            content: JSON.stringify({
              candidates: [{ name: 'Ayam Goreng', preparation: 'fried', estimatedGrams: 100 }],
            }),
          },
        },
      ],
    });
  });
  const logs: unknown[] = [];
  const candidates = await provider(pool, {
    portionSize: 'medium',
    cookingMethod: 'fried',
    description: 'Pecel ayam',
    report: (event) => logs.push(event),
  });
  assert.deepEqual(queryArgs.at(-1), ['Ayam Goreng', 'fried', 1]);
  assert.equal(candidates[0]?.preparation, 'fried');
  assert.equal(candidates[0]?.catalogItemId, null);
  assert.match(JSON.stringify(logs), /"references":1/u);
  assert.doesNotMatch(JSON.stringify(logs), /Pecel ayam/u);
});

test('pencarian foto memakai istilah publik dan membutuhkan bukti sebelum memakai padanan', async () => {
  const pool = {
    query: async (_sql: string, params: unknown[]) => ({
      rows:
        params[0] === 'Tahu kukus'
          ? [{ id: 'record', name: 'Tahu kukus', aliases: [], preparation: 'steamed' }]
          : [],
    }),
  } as unknown as Pool;
  const logs: unknown[] = [];
  let corroborated = true;
  const provider = createDeepSeekVisionProvider(config, async (url, request) => {
    if (String(url).endsWith('/v1/tools/search')) {
      const { query } = JSON.parse(String(request?.body));
      assert.equal(query, 'bahan makanan Indonesia tahu kukus');
      return Response.json({
        results: [
          {
            title: 'Cara menyiapkan tahu',
            url: 'https://food.example.invalid/tahu',
            summary: corroborated
              ? 'Tahu kukus kampung adalah sebutan lain untuk tahu kukus.'
              : 'Coba tahu goreng bersama nasi.',
          },
        ],
      });
    }
    return Response.json({
      choices: [
        {
          message: {
            content: JSON.stringify({
              candidates: [
                {
                  name: 'Tahu kukus kampung',
                  equivalentName: 'Tahu kukus',
                  preparation: 'steamed',
                  estimatedGrams: 89,
                },
              ],
            }),
          },
        },
      ],
    });
  });
  const scan = () =>
    provider(pool, {
      portionSize: 'medium',
      cookingMethod: 'boiled',
      imageBase64: 'private-photo',
      imageContentType: 'image/jpeg',
      description: 'Saya makan dengan teman.',
      report: (event) => logs.push(event),
    });
  assert.equal((await scan())[0]?.catalogItemId, 'record');
  corroborated = false;
  assert.equal((await scan())[0]?.catalogItemId, null);
  assert.match(JSON.stringify(logs), /"webMatches":1/u);
  assert.doesNotMatch(JSON.stringify(logs), /private-photo|teman/u);
});
