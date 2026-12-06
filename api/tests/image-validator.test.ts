import assert from 'node:assert/strict';
import test from 'node:test';
import { crc32 } from 'node:zlib';

import { MAX_IMAGE_BYTES, sanitizeImage } from '../src/modules/media/image-validator.ts';

function pngChunk(type: string, data: Buffer) {
  const head = Buffer.alloc(8);
  head.writeUInt32BE(data.length, 0);
  head.write(type, 4, 'latin1');
  const body = Buffer.concat([head.subarray(4), data]);
  const tail = Buffer.alloc(4);
  tail.writeUInt32BE(crc32(body) >>> 0, 0);
  return Buffer.concat([head, data, tail]);
}

function makePng(width: number, height: number, extraChunks: Buffer[] = []) {
  const sig = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 2;
  return Buffer.concat([
    sig,
    pngChunk('IHDR', ihdr),
    ...extraChunks,
    pngChunk('IDAT', Buffer.from([0x78, 0x9c, 0x03, 0x00, 0x00, 0x00, 0x00, 0x01])),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
}

function makeJpeg(width: number, height: number, includeExif = true) {
  const soi = Buffer.from([0xff, 0xd8]);
  const app0 = Buffer.from([0xff, 0xe0, 0x00, 0x04, 0x00, 0x00]);
  const exifPayload = Buffer.from('Exif\0\0GPS_LAT_SECRET_6.2088');
  const app1Head = Buffer.alloc(4);
  app1Head[0] = 0xff;
  app1Head[1] = 0xe1;
  app1Head.writeUInt16BE(exifPayload.length + 2, 2);
  const app1 = Buffer.concat([app1Head, exifPayload]);
  const sof0 = Buffer.from([
    0xff,
    0xc0,
    0x00,
    0x0b,
    0x08,
    (height >> 8) & 0xff,
    height & 0xff,
    (width >> 8) & 0xff,
    width & 0xff,
    0x01,
    0x01,
    0x11,
    0x00,
  ]);
  const sos = Buffer.from([0xff, 0xda, 0x00, 0x08, 0x01, 0x01, 0x00, 0x00, 0x3f, 0x00, 0x00]);
  const eoi = Buffer.from([0xff, 0xd9]);
  return Buffer.concat(
    includeExif ? [soi, app0, app1, sof0, sos, eoi] : [soi, app0, sof0, sos, eoi],
  );
}

test('validator menghapus segmen EXIF lokasi dari JPEG dan mempertahankan dimensi', () => {
  const raw = makeJpeg(640, 480, true);
  assert.ok(raw.includes(Buffer.from('GPS_LAT_SECRET')));
  const result = sanitizeImage(raw, 'image/jpeg; charset=binary');
  assert.equal(result.ok, true);
  assert.equal(result.image.width, 640);
  assert.equal(result.image.height, 480);
  assert.equal(result.image.extension, 'jpg');
  assert.equal(result.image.buffer.includes(Buffer.from('GPS_LAT_SECRET')), false);
});

test('validator menghapus chunk metadata teks/EXIF PNG dan menolak dimensi berlebih atau tipe palsu', () => {
  const withText = makePng(320, 240, [pngChunk('tEXt', Buffer.from('GPS\0-6.2,106.8'))]);
  assert.ok(withText.includes(Buffer.from('106.8')));
  const cleaned = sanitizeImage(withText, 'image/png');
  assert.equal(cleaned.ok, true);
  assert.equal(cleaned.image.width, 320);
  assert.equal(cleaned.image.height, 240);
  assert.equal(cleaned.image.buffer.includes(Buffer.from('106.8')), false);

  assert.deepEqual(sanitizeImage(withText, 'image/jpeg'), { ok: false, reason: 'TYPE_MISMATCH' });
  assert.deepEqual(sanitizeImage(Buffer.from('<svg></svg>'), 'image/png'), {
    ok: false,
    reason: 'UNSUPPORTED_FORMAT',
  });
  assert.deepEqual(sanitizeImage(makePng(4097, 100), 'image/png'), {
    ok: false,
    reason: 'DIMENSIONS',
  });
  assert.deepEqual(sanitizeImage(Buffer.alloc(MAX_IMAGE_BYTES + 1), 'image/png'), {
    ok: false,
    reason: 'TOO_LARGE',
  });
});
