import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';

import { createLocalOtpMailer } from '../src/modules/auth/local-otp-mail.ts';

test('Mailpit menerima kode OTP lokal hanya di alamat pendaftaran sintetis', async () => {
  const challengeId = randomUUID();
  const recipient = `Fixture-${challengeId}@example.invalid`;
  const code = '012345';
  await createLocalOtpMailer()({ recipient, challengeId, code });

  const inbox = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  assert.equal(inbox.status, 200);
  const { messages } = await inbox.json();
  const message = messages.find(
    (entry: { To: { Address: string }[] }) =>
      entry.To.length === 1 && entry.To[0]?.Address === recipient,
  );
  assert.ok(message, 'Pesan harus diterima di alamat persis yang dikirim');
  const detail = await fetch(
    `http://127.0.0.1:8025/api/v1/message/${encodeURIComponent(message.ID)}`,
    {
      signal: AbortSignal.timeout(3_000),
    },
  );
  assert.equal(detail.status, 200);
  const contents = await detail.json();
  assert.equal(contents.Subject, 'Kode verifikasi seporsee');
  assert.ok(contents.Text.includes(code), 'Badan email harus memuat kode enam digit');
  assert.ok(!contents.Subject.includes(code), 'Subjek email harus bebas dari kode');
});
