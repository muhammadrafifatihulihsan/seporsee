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

const RESEND_TIMEOUT_MS = 10_000;
const EMAIL_PATTERN = /^[^@\s<>,;:"\\]+@[^@\s<>,;:"\\]+$/u;
const UUID_PATTERN = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/iu;

function buildEmailHtml(purpose: 'registration' | 'password-reset', code: string): string {
  if (purpose === 'registration') {
    return [
      '<div style="font-family:Arial,sans-serif;max-width:480px;margin:0 auto;padding:24px;color:#11231B;">',
      '<h2 style="margin:0 0 12px;color:#1F4536;">Verifikasi Email seporsee</h2>',
      '<p style="margin:0 0 16px;line-height:1.5;">Gunakan kode 6 digit berikut untuk menyelesaikan pendaftaran akun seporsee Anda (berlaku 10 menit):</p>',
      `<div style="font-size:28px;font-weight:700;letter-spacing:6px;text-align:center;padding:16px;background:#EFFAF3;border:1px solid #C8E6D6;border-radius:12px;color:#1F4536;">${code}</div>`,
      '<p style="margin:16px 0 0;font-size:13px;color:#526B5F;">Jika Anda tidak meminta kode ini, abaikan email ini.</p>',
      '</div>',
    ].join('');
  }
  return [
    '<div style="font-family:Arial,sans-serif;max-width:480px;margin:0 auto;padding:24px;color:#11231B;">',
    '<h2 style="margin:0 0 12px;color:#1F4536;">Pemulihan Kata Sandi seporsee</h2>',
    '<p style="margin:0 0 16px;line-height:1.5;">Salin token sekali pakai berikut ke aplikasi seporsee untuk mengganti kata sandi Anda (berlaku 10 menit):</p>',
    `<div style="font-family:monospace;font-size:15px;font-weight:700;word-break:break-all;padding:14px;background:#EFFAF3;border:1px solid #C8E6D6;border-radius:12px;color:#1F4536;">${code}</div>`,
    '<p style="margin:16px 0 0;font-size:13px;color:#526B5F;">Jika Anda tidak meminta pemulihan kata sandi, abaikan email ini.</p>',
    '</div>',
  ].join('');
}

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

    const html = buildEmailHtml(purpose, code);

    let response: Response;
    try {
      response = await fetchImpl(`${config.endpoint.replace(/\/+$/u, '')}/emails`, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${config.apiKey}`,
          'content-type': 'application/json',
          'idempotency-key': `seporsee-${purpose}-${challengeId}`,
        },
        body: JSON.stringify({ from: config.from, to: [recipient], subject, text, html }),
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
