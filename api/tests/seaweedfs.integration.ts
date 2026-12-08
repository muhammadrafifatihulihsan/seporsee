import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import test from 'node:test';

import { createS3Storage } from '../src/plugins/s3-storage.ts';

const instances = [
  { name: 'dev', endpoint: 'http://127.0.0.1:8333', bucket: 'seporsee-media-dev' },
  { name: 'test', endpoint: 'http://127.0.0.1:28333', bucket: 'seporsee-media-test' },
] as const;

function credentials(name: (typeof instances)[number]['name']): string {
  const file = new URL(`../.local/seaweedfs/s3-${name}.json`, import.meta.url);
  const settings = JSON.parse(readFileSync(file, 'utf8'));
  const login = settings.identities?.[0]?.credentials?.[0];
  assert.ok(
    typeof login?.accessKey === 'string' &&
      /^[a-zA-Z0-9-]+$/u.test(login.accessKey) &&
      typeof login.secretKey === 'string' &&
      /^[a-f0-9]{64}$/u.test(login.secretKey),
    'Expected generated local S3 credentials',
  );
  return `${login.accessKey}:${login.secretKey}`;
}

function request(method: 'GET' | 'PUT' | 'HEAD' | 'DELETE', url: string, login?: string) {
  const fixture = 'seporsee synthetic S3 fixture';
  const directives = [`url = "${url}"`];
  if (login) {
    directives.push('aws-sigv4 = "aws:amz:us-east-1:s3"', `user = "${login}"`);
  }
  if (method === 'HEAD') {
    directives.push('head');
  } else {
    directives.push(`request = "${method}"`);
  }
  if (method === 'PUT') directives.push(`data-binary = "${fixture}"`);

  const output = execFileSync(
    'curl',
    [
      '-q',
      '--silent',
      '--show-error',
      '--noproxy',
      '*',
      '--max-time',
      '5',
      '--write-out',
      '\n%{http_code}',
      '--config',
      '-',
    ],
    { encoding: 'utf8', input: directives.join('\n') },
  );
  const separator = output.lastIndexOf('\n');
  return { status: Number(output.slice(separator + 1)), body: output.slice(0, separator) };
}

test('bucket lokal privat serta volume dev dan test memakai identitas terpisah', () => {
  for (const instance of instances) {
    const login = credentials(instance.name);
    const otherLogin = credentials(instance.name === 'dev' ? 'test' : 'dev');
    const object = `${instance.endpoint}/${instance.bucket}/smoke/${randomUUID()}.txt`;
    const uploaded = request('PUT', object, login);
    assert.equal(uploaded.status, 200, `${instance.name} PUT`);
    try {
      assert.equal(request('HEAD', object, login).status, 200, `${instance.name} HEAD`);
      assert.deepEqual(request('GET', object, login), {
        status: 200,
        body: 'seporsee synthetic S3 fixture',
      });
      assert.equal(request('GET', object).status, 403, `${instance.name} anonymous GET`);
      assert.equal(
        request('GET', object, otherLogin).status,
        403,
        `${instance.name} foreign login`,
      );
    } finally {
      assert.equal(request('DELETE', object, login).status, 204, `${instance.name} DELETE`);
    }
    assert.equal(request('HEAD', object, login).status, 404, `${instance.name} deleted HEAD`);
  }
});

test('klien S3 SigV4 aplikasi dapat PUT, GET, dan DELETE objek privat pada SeaweedFS uji', async () => {
  const file = new URL('../.local/seaweedfs/s3-test.json', import.meta.url);
  const settings = JSON.parse(readFileSync(file, 'utf8'));
  const login = settings.identities?.[0]?.credentials?.[0];
  const storage = createS3Storage(
    {
      endpoint: new URL('http://127.0.0.1:28333'),
      region: 'us-east-1',
      mediaBucket: 'seporsee-media-test',
      knowledgeBucket: undefined,
      accessKeyId: login.accessKey,
      secretAccessKey: login.secretKey,
    },
    'seporsee-media-test',
  );
  const key = `journal/smoke/${randomUUID()}/image.jpg`;
  const payload = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
  await storage.put(key, payload, 'image/jpeg');
  try {
    const read = await storage.get(key);
    assert.ok(read);
    assert.deepEqual(read.body, payload);
  } finally {
    await storage.delete(key);
  }
  assert.equal(await storage.get(key), undefined);
  await storage.delete(key);
});
