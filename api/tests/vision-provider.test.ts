import assert from 'node:assert/strict';
import test from 'node:test';
import type { Pool } from 'pg';

import { createDeepSeekVisionProvider } from '../src/modules/scans/vision-provider.ts';

const config = {
  apiKey: 'test-key',
  baseUrl: 'https://vision.example.invalid',
  visionModel: 'vision-test',
  chatModel: 'chat-test',
};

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
