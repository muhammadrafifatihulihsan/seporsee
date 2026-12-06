import { createHash } from 'node:crypto';
import { crc32 } from 'node:zlib';

export const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
export const MAX_IMAGE_SIDE = 4096;
export const MAX_IMAGE_PIXELS = 16_000_000;

export type ImageRejection =
  | 'TOO_LARGE'
  | 'UNSUPPORTED_FORMAT'
  | 'TYPE_MISMATCH'
  | 'CORRUPT'
  | 'DIMENSIONS';

export interface SanitizedImage {
  readonly buffer: Buffer;
  readonly contentType: 'image/jpeg' | 'image/png';
  readonly extension: 'jpg' | 'png';
  readonly width: number;
  readonly height: number;
  readonly sha256: Buffer;
}

const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
/** Potongan PNG pembawa metadata atau waktu yang tidak dibutuhkan untuk menampilkan gambar. */
const PNG_STRIPPED = new Set(['eXIf', 'tEXt', 'iTXt', 'zTXt', 'tIME']);
const SOF_MARKERS = new Set([
  0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7, 0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf,
]);

type Parsed = { ok: true; image: SanitizedImage } | { ok: false; reason: ImageRejection };
const reject = (reason: ImageRejection): Parsed => ({ ok: false, reason });

function withinLimits(width: number, height: number) {
  return (
    width >= 1 &&
    height >= 1 &&
    width <= MAX_IMAGE_SIDE &&
    height <= MAX_IMAGE_SIDE &&
    width * height <= MAX_IMAGE_PIXELS
  );
}

function finish(
  buffer: Buffer,
  contentType: SanitizedImage['contentType'],
  width: number,
  height: number,
): Parsed {
  return {
    ok: true,
    image: {
      buffer,
      contentType,
      extension: contentType === 'image/png' ? 'png' : 'jpg',
      width,
      height,
      sha256: createHash('sha256').update(buffer).digest(),
    },
  };
}

function sanitizeJpeg(input: Buffer): Parsed {
  const kept: Buffer[] = [input.subarray(0, 2)];
  let offset = 2;
  let size: { width: number; height: number } | undefined;
  while (offset < input.length) {
    if (input[offset] !== 0xff) return reject('CORRUPT');
    let marker = input[offset + 1];
    while (marker === 0xff && offset + 2 < input.length) {
      offset += 1;
      marker = input[offset + 1];
    }
    if (marker === undefined) return reject('CORRUPT');
    if (marker === 0xd9) {
      kept.push(input.subarray(offset, offset + 2));
      offset += 2;
      break;
    }
    if (marker === 0x00 || (marker >= 0xd0 && marker <= 0xd7) || marker === 0x01) {
      kept.push(input.subarray(offset, offset + 2));
      offset += 2;
      continue;
    }
    if (offset + 4 > input.length) return reject('CORRUPT');
    const length = input.readUInt16BE(offset + 2);
    const end = offset + 2 + length;
    if (length < 2 || end > input.length) return reject('CORRUPT');
    const segment = input.subarray(offset, end);
    if (SOF_MARKERS.has(marker)) {
      if (length < 8) return reject('CORRUPT');
      const components = input[offset + 9];
      if (components !== 1 && components !== 3) return reject('UNSUPPORTED_FORMAT');
      size = { height: input.readUInt16BE(offset + 5), width: input.readUInt16BE(offset + 7) };
    }
    // APP0 (JFIF) tetap ada. APP1 (EXIF/XMP), APP2-APP15 dan komentar dibuang.
    const isMetadata = (marker >= 0xe1 && marker <= 0xef) || marker === 0xfe;
    if (!isMetadata) kept.push(segment);
    offset = end;
    if (marker === 0xda) {
      // Data entropi mengikuti SOS sampai penanda EOI, jadi sisanya disalin utuh.
      if (!size) return reject('CORRUPT');
      kept.push(input.subarray(offset));
      offset = input.length;
      if (input.at(-2) !== 0xff || input.at(-1) !== 0xd9) return reject('CORRUPT');
      break;
    }
  }
  if (!size) return reject('CORRUPT');
  if (!withinLimits(size.width, size.height)) return reject('DIMENSIONS');
  return finish(Buffer.concat(kept), 'image/jpeg', size.width, size.height);
}

function sanitizePng(input: Buffer): Parsed {
  const kept: Buffer[] = [PNG_SIGNATURE];
  let offset = PNG_SIGNATURE.length;
  let size: { width: number; height: number } | undefined;
  let sawData = false;
  let sawEnd = false;
  while (offset + 12 <= input.length && !sawEnd) {
    const length = input.readUInt32BE(offset);
    const type = input.toString('latin1', offset + 4, offset + 8);
    const end = offset + 12 + length;
    if (length > input.length || end > input.length) return reject('CORRUPT');
    const data = input.subarray(offset + 8, offset + 8 + length);
    const stored = input.readUInt32BE(offset + 8 + length);
    if (crc32(input.subarray(offset + 4, offset + 8 + length)) !== stored) return reject('CORRUPT');
    if (!size) {
      if (type !== 'IHDR' || length !== 13) return reject('CORRUPT');
      size = { width: data.readUInt32BE(0), height: data.readUInt32BE(4) };
      if (!withinLimits(size.width, size.height)) return reject('DIMENSIONS');
    }
    if (type === 'IDAT') sawData = true;
    if (type === 'IEND') sawEnd = true;
    if (!PNG_STRIPPED.has(type)) kept.push(input.subarray(offset, end));
    offset = end;
  }
  if (!size || !sawData || !sawEnd || offset !== input.length) return reject('CORRUPT');
  return finish(Buffer.concat(kept), 'image/png', size.width, size.height);
}

/**
 * Memeriksa isi gambar sebenarnya, membandingkannya dengan tipe yang dinyatakan, lalu membuang
 * metadata lokasi dan kamera. Hasilnya adalah byte yang aman disimpan.
 */
export function sanitizeImage(
  input: Buffer,
  declaredType: string,
): { ok: true; image: SanitizedImage } | { ok: false; reason: ImageRejection } {
  if (input.length === 0 || input.length > MAX_IMAGE_BYTES) return reject('TOO_LARGE');
  const isJpeg = input.length > 4 && input[0] === 0xff && input[1] === 0xd8 && input[2] === 0xff;
  const isPng = input.length > 8 && input.subarray(0, 8).equals(PNG_SIGNATURE);
  if (!isJpeg && !isPng) return reject('UNSUPPORTED_FORMAT');
  const declared = declaredType.split(';')[0]?.trim().toLowerCase();
  if ((isJpeg && declared !== 'image/jpeg') || (isPng && declared !== 'image/png')) {
    return reject('TYPE_MISMATCH');
  }
  return isJpeg ? sanitizeJpeg(input) : sanitizePng(input);
}
