import { createHash, createHmac } from 'node:crypto';

import type { S3Config } from '../config/s3.ts';

/** Antarmuka tipis atas penyimpanan objek privat. Kunci objek selalu dibuat server. */
export interface ObjectStorage {
  put(key: string, body: Buffer, contentType: string): Promise<void>;
  get(key: string): Promise<{ body: Buffer; contentType: string } | undefined>;
  /** Objek yang sudah tidak ada dianggap berhasil dihapus. */
  delete(key: string): Promise<void>;
}

const REQUEST_TIMEOUT_MS = 30_000;
const sha256Hex = (value: Buffer | string) => createHash('sha256').update(value).digest('hex');
const hmac = (key: Buffer | string, value: string) =>
  createHmac('sha256', key).update(value).digest();

function encodeSegment(segment: string) {
  return encodeURIComponent(segment).replace(
    /[!'()*]/gu,
    (char) => `%${char.charCodeAt(0).toString(16).toUpperCase()}`,
  );
}

/** Klien S3 path-style dengan AWS Signature V4. Cukup untuk PUT, GET, dan DELETE objek. */
export function createS3Storage(config: S3Config, bucket: string): ObjectStorage {
  const base = config.endpoint;
  const basePath = base.pathname.replace(/\/+$/u, '');

  async function send(method: 'PUT' | 'GET' | 'DELETE', key: string, body?: Buffer, type?: string) {
    const path = `${basePath}/${encodeSegment(bucket)}/${key.split('/').map(encodeSegment).join('/')}`;
    const payload = body ?? Buffer.alloc(0);
    const payloadHash = sha256Hex(payload);
    const stamp = new Date().toISOString().replace(/[:-]|\.\d{3}/gu, '');
    const day = stamp.slice(0, 8);
    const headers: Record<string, string> = {
      host: base.host,
      'x-amz-content-sha256': payloadHash,
      'x-amz-date': stamp,
    };
    if (type) headers['content-type'] = type;
    const names = Object.keys(headers).sort();
    const canonicalHeaders = names.map((name) => `${name}:${headers[name]}\n`).join('');
    const signedHeaders = names.join(';');
    const canonicalRequest = [method, path, '', canonicalHeaders, signedHeaders, payloadHash].join(
      '\n',
    );
    const scope = `${day}/${config.region}/s3/aws4_request`;
    const stringToSign = ['AWS4-HMAC-SHA256', stamp, scope, sha256Hex(canonicalRequest)].join('\n');
    const signingKey = hmac(
      hmac(hmac(hmac(`AWS4${config.secretAccessKey}`, day), config.region), 's3'),
      'aws4_request',
    );
    const signature = createHmac('sha256', signingKey).update(stringToSign).digest('hex');
    const sendHeaders = Object.fromEntries(
      Object.entries(headers).filter(([name]) => name !== 'host'),
    );
    return fetch(`${base.origin}${path}`, {
      method,
      headers: {
        ...sendHeaders,
        authorization: `AWS4-HMAC-SHA256 Credential=${config.accessKeyId}/${scope}, SignedHeaders=${signedHeaders}, Signature=${signature}`,
      },
      ...(body ? { body: new Uint8Array(body) } : {}),
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
  }

  return {
    async put(key, body, contentType) {
      const response = await send('PUT', key, body, contentType);
      await response.arrayBuffer();
      if (!response.ok) throw new Error(`Object storage PUT failed with ${response.status}`);
    },
    async get(key) {
      const response = await send('GET', key);
      if (response.status === 404) {
        await response.arrayBuffer();
        return undefined;
      }
      if (!response.ok) {
        await response.arrayBuffer();
        throw new Error(`Object storage GET failed with ${response.status}`);
      }
      return {
        body: Buffer.from(await response.arrayBuffer()),
        contentType: response.headers.get('content-type') ?? 'application/octet-stream',
      };
    },
    async delete(key) {
      const response = await send('DELETE', key);
      await response.arrayBuffer();
      if (!response.ok && response.status !== 404) {
        throw new Error(`Object storage DELETE failed with ${response.status}`);
      }
    },
  };
}
