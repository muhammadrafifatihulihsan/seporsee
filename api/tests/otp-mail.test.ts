import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { once } from 'node:events';
import { createServer } from 'node:net';
import test from 'node:test';

import { createLocalOtpMailer } from '../src/modules/auth/local-otp-mail.ts';

test('pengirim OTP menolak daftar penerima dan nilai yang bisa mengubah header email', async () => {
  const send = createLocalOtpMailer();
  for (const recipient of [
    'one@example.invalid,two@example.invalid',
    'one@example.invalid\r\nCc: two@example.invalid',
  ]) {
    await assert.rejects(
      send({ recipient, challengeId: randomUUID(), code: '012345' }),
      /Invalid OTP email input/u,
    );
  }
  await assert.rejects(
    send({ recipient: 'one@example.invalid', challengeId: randomUUID(), code: '12345' }),
    /Invalid OTP email input/u,
  );
});

test('kegagalan SMTP dikembalikan tanpa isi pesan atau alamat penerima', async (t) => {
  const smtp = createServer((socket) => {
    socket.end('421 Synthetic rejection for fixture@example.invalid\r\n');
  });
  smtp.listen({ host: '127.0.0.1', port: 0 });
  await once(smtp, 'listening');
  t.after(() => {
    smtp.close();
  });
  const address = smtp.address();
  assert.ok(address && typeof address === 'object');

  await assert.rejects(
    createLocalOtpMailer(address.port)({
      recipient: 'fixture@example.invalid',
      challengeId: randomUUID(),
      code: '012345',
    }),
    { message: 'Local SMTP delivery failed' },
  );
});
