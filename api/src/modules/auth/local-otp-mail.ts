import nodemailer from 'nodemailer';

export interface RegistrationOtpEmail {
  readonly recipient: string;
  readonly challengeId: string;
  readonly code: string;
}

const sender = 'seporsee@example.invalid';

/** Membatasi pengiriman OTP pengembangan ke penangkap pesan SMTP lokal. */
export function createLocalOtpMailer(port = 1025) {
  const transport = nodemailer.createTransport({
    host: '127.0.0.1',
    port,
    secure: false,
    connectionTimeout: 3_000,
    greetingTimeout: 3_000,
    socketTimeout: 3_000,
    disableFileAccess: true,
    disableUrlAccess: true,
  });

  return async ({ recipient, challengeId, code }: RegistrationOtpEmail): Promise<void> => {
    if (
      !/^[^@\s<>,;:"\\]+@[^@\s<>,;:"\\]+$/u.test(recipient) ||
      !/^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/iu.test(challengeId) ||
      !/^[0-9]{6}$/u.test(code)
    ) {
      throw new Error('Invalid OTP email input');
    }

    try {
      await transport.sendMail({
        from: sender,
        to: { name: '', address: recipient },
        envelope: { from: sender, to: [recipient] },
        messageId: `<registration-${challengeId}@example.invalid>`,
        subject: 'Kode verifikasi seporsee',
        text: `Kode verifikasi akun seporsee Anda adalah ${code}.\n\nJika Anda tidak meminta kode ini, abaikan email ini.`,
      });
    } catch {
      throw new Error('Local SMTP delivery failed');
    }
  };
}
