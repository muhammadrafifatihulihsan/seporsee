import {
  createLocalOtpMailer,
  createLocalPasswordResetMailer,
  type RegistrationOtpEmail,
} from './local-otp-mail.ts';

export type EmailTransportConfig =
  | { readonly transport: 'smtp'; readonly smtpHost: string; readonly smtpPort: number }
  | {
      readonly transport: 'resend';
      readonly apiKey: string;
      readonly from: string;
      readonly endpoint: string;
    };

const RESEND_TIMEOUT_MS = 5_000;
const EMAIL_PATTERN = /^[^@\s<>,;:"\\]+@[^@\s<>,;:"\\]+$/u;
const UUID_PATTERN = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/iu;

/**
 * Mengirim email OTP atau pemulihan sandi lewat Resend HTTPS dengan kunci idempotensi per challenge.
 * Kesalahan penyedia diringkas agar kredensial dan alamat penerima tidak bocor ke log.
 */
export function createResendMailer(
  config: Extract<EmailTransportConfig, { readonly transport: 'resend' }>,
  purpose: 'registration' | 'password-reset',
  fetchImpl: typeof fetch = fetch,
) {
  return async ({ recipient, challengeId, code }: RegistrationOtpEmail): Promise<void> => {
    const expectedCode = purpose === 'registration' ? /^[0-9]{6}$/u : /^[A-Za-z0-9_-]{43}$/u;
    if (
      !EMAIL_PATTERN.test(recipient) ||
      !UUID_PATTERN.test(challengeId) ||
      !expectedCode.test(code)
    ) {
      throw new Error('Invalid OTP email input');
    }
    const subject =
      purpose === 'registration' ? 'Kode verifikasi seporsee' : 'Pemulihan kata sandi seporsee';
    const text =
      purpose === 'registration'
        ? `Kode verifikasi akun seporsee Anda adalah ${code}.\n\nJika Anda tidak meminta kode ini, abaikan email ini.`
        : `Salin token berikut untuk mengganti kata sandi seporsee:\n\n${code}\n\nJika Anda tidak meminta pemulihan, abaikan email ini.`;

    let response: Response;
    try {
      response = await fetchImpl(`${config.endpoint.replace(/\/+$/u, '')}/emails`, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${config.apiKey}`,
          'content-type': 'application/json',
          'idempotency-key': `seporsee-${purpose}-${challengeId}`,
        },
        body: JSON.stringify({ from: config.from, to: [recipient], subject, text }),
        signal: AbortSignal.timeout(RESEND_TIMEOUT_MS),
      });
      await response.arrayBuffer();
    } catch {
      throw new Error('Resend delivery failed');
    }
    if (!response.ok) throw new Error(`Resend delivery rejected (${response.status})`);
  };
}

export function createAuthEmailSender(
  config: EmailTransportConfig,
  purpose: 'registration' | 'password-reset',
) {
  if (config.transport === 'resend') return createResendMailer(config, purpose);
  return purpose === 'registration'
    ? createLocalOtpMailer(config.smtpPort, config.smtpHost)
    : createLocalPasswordResetMailer(config.smtpPort, config.smtpHost);
}
