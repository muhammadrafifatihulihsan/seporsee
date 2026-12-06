import nodemailer from 'nodemailer';

export interface RegistrationOtpEmail {
  readonly recipient: string;
  readonly challengeId: string;
  readonly code: string;
}

const sender = 'seporsee@example.invalid';

function createLocalMailer(
  port: number,
  purpose: 'registration' | 'password-reset',
  host = '127.0.0.1',
) {
  const transport = nodemailer.createTransport({
    host,
    port,
    secure: false,
    connectionTimeout: 3_000,
    greetingTimeout: 3_000,
    socketTimeout: 3_000,
    disableFileAccess: true,
    disableUrlAccess: true,
  });

  return async ({ recipient, challengeId, code }: RegistrationOtpEmail): Promise<void> => {
    const expectedCode = purpose === 'registration' ? /^[0-9]{6}$/u : /^[A-Za-z0-9_-]{43}$/u;
    if (
      !/^[^@\s<>,;:"\\]+@[^@\s<>,;:"\\]+$/u.test(recipient) ||
      !/^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/iu.test(challengeId) ||
      !expectedCode.test(code)
    ) {
      throw new Error('Invalid OTP email input');
    }

    try {
      await transport.sendMail({
        from: sender,
        to: { name: '', address: recipient },
        envelope: { from: sender, to: [recipient] },
        messageId: `<${purpose}-${challengeId}@example.invalid>`,
        subject:
          purpose === 'registration' ? 'Kode verifikasi seporsee' : 'Pemulihan kata sandi seporsee',
        text:
          purpose === 'registration'
            ? `Kode verifikasi akun seporsee Anda adalah ${code}.\n\nJika Anda tidak meminta kode ini, abaikan email ini.`
            : `Salin token berikut untuk mengganti kata sandi seporsee:\n\n${code}\n\nJika Anda tidak meminta pemulihan, abaikan email ini.`,
      });
    } catch {
      throw new Error('Local SMTP delivery failed');
    }
  };
}

/** Membatasi pengiriman OTP pengembangan ke penangkap pesan SMTP lokal atau host terkonfigurasi. */
export function createLocalOtpMailer(port = 1025, host = '127.0.0.1') {
  return createLocalMailer(port, 'registration', host);
}

export function createLocalPasswordResetMailer(port = 1025, host = '127.0.0.1') {
  return createLocalMailer(port, 'password-reset', host);
}
