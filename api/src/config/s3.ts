/** Pengaturan penyimpanan objek berkompatibilitas S3 (SeaweedFS lokal atau Cloudflare R2). */
export interface S3Config {
  readonly endpoint: URL;
  readonly region: string;
  readonly mediaBucket: string;
  readonly knowledgeBucket: string | undefined;
  readonly accessKeyId: string;
  readonly secretAccessKey: string;
}

const S3_VARIABLES = [
  'S3_ENDPOINT',
  'S3_REGION',
  'S3_BUCKET_MEDIA',
  'S3_BUCKET_KNOWLEDGE',
  'S3_ACCESS_KEY_ID',
  'S3_SECRET_ACCESS_KEY',
] as const;
const BUCKET_PATTERN = /^[a-z0-9][a-z0-9.-]{2,62}$/u;

/** Mengembalikan undefined bila tidak ada variabel S3 aktif. Pesan galat tidak memuat nilai rahasia. */
export function loadS3Config(env: NodeJS.ProcessEnv): S3Config | undefined {
  const activeKeys = [
    'S3_ENDPOINT',
    'S3_BUCKET_MEDIA',
    'S3_BUCKET_KNOWLEDGE',
    'S3_ACCESS_KEY_ID',
    'S3_SECRET_ACCESS_KEY',
  ] as const;
  const provided = activeKeys.filter((name) => env[name]?.trim());
  if (provided.length === 0) return undefined;

  const read = (name: (typeof S3_VARIABLES)[number]) => env[name]?.trim() ?? '';
  for (const required of [
    'S3_ENDPOINT',
    'S3_BUCKET_MEDIA',
    'S3_ACCESS_KEY_ID',
    'S3_SECRET_ACCESS_KEY',
  ] as const) {
    if (!read(required)) throw new Error(`${required} is required when S3 storage is configured`);
  }
  const endpoint = URL.parse(read('S3_ENDPOINT'));
  if (!endpoint || !['http:', 'https:'].includes(endpoint.protocol) || endpoint.username) {
    throw new Error('S3_ENDPOINT must be an http(s) URL without credentials');
  }
  const host = endpoint.hostname.replace(/^\[(.+)\]$/u, '$1');
  const loopback = ['localhost', '127.0.0.1', '::1'].includes(host);
  if (endpoint.protocol === 'http:' && !loopback) {
    throw new Error('S3_ENDPOINT must use https outside loopback');
  }
  const mediaBucket = read('S3_BUCKET_MEDIA');
  const knowledgeBucket = read('S3_BUCKET_KNOWLEDGE') || undefined;
  for (const bucket of [mediaBucket, knowledgeBucket]) {
    if (bucket !== undefined && !BUCKET_PATTERN.test(bucket)) {
      throw new Error('S3 bucket names must be 3-63 lowercase letters, digits, dots or hyphens');
    }
  }
  const accessKeyId = read('S3_ACCESS_KEY_ID');
  if (!/^[A-Za-z0-9_-]{3,128}$/u.test(accessKeyId)) {
    throw new Error('S3_ACCESS_KEY_ID has an unsupported format');
  }
  return {
    endpoint,
    region: read('S3_REGION') || 'us-east-1',
    mediaBucket,
    knowledgeBucket,
    accessKeyId,
    secretAccessKey: read('S3_SECRET_ACCESS_KEY'),
  };
}
