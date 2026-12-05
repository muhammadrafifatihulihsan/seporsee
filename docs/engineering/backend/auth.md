# Android authentication and email OTP

Fastify owns seporsee accounts and sessions in PostgreSQL. Google supplies identity for Google sign-in. Mailpit captures local transactional mail and Resend HTTPS delivers staging and production mail using separate sender settings and credentials.

## Native Google sign-in on Android

1. Configure Google Auth Platform for Android package `id.seporsee.app`. Register the Android OAuth client against the signing certificate SHA-1 used by debug, local release, or Play App Signing. Create a Web OAuth client ID as the audience for backend validation.
2. Use Credential Manager through compatible Flutter `google_sign_in` support, or a native Android integration if the plugin lacks required behavior. Pass the Web client ID as `serverClientId`. The Google button opens the system account picker within the Android flow. Google controls account selection, account addition, and consent. Test cancellation, multiple accounts, and a device without a signed-in Google account.
3. Exchange the Google ID token over HTTPS. Validate the signature with Google's keys, issuer, audience, expiry, and any nonce through an official verifier or reviewed OIDC library. Choose a production flow with a server-issued single-use nonce and verify replay handling. Store provider plus `sub` as stable identity. Use only `openid`, `email` and `profile`.
4. Issue a seporsee session after verification. Record accepted legal versions before activating a new account. If an email matches an existing account, require proof of ownership before linking. Apply Google's email authority rules for third-party addresses. The Google flow does not send a seporsee email OTP.
5. Separate debug/staging and release configuration. Set test users and support contacts, and complete any required Google branding review. Verify the actual distribution APK and certificate.

[Credential Manager](https://developer.android.com/identity/sign-in/credential-manager-siwg-implementation) · [Flutter Android plugin](https://pub.dev/packages/google_sign_in_android) · [Google token verification](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token) · [Google release guidance](https://developers.google.com/identity/siwg/best-practices)

## Email registration, password, and recovery

1. **Register.** Validate input and legal consent, create a pending account, and hash passwords with Argon2id. Generate a cryptographically random six-digit code, including leading zeroes. The OTP proves control of the inbox.
2. **Store the challenge.** Bind the challenge ID to the pending identity or account, address, and purpose. Store a keyed digest such as HMAC with a distinct secret. A six-digit code has low entropy, so an unkeyed digest alone offers weak protection after a database exposure. Keep raw codes inside the delivery boundary and redact passwords, codes, tokens and digests.
3. **Deliver.** Send after the creation transaction. Use Mailpit in local development and Resend `POST /emails` in staging and production. Reuse the provider `Idempotency-Key` when repeating the same valid message. A new challenge and send use a new message ID. Track provider acceptance separately from delivery. Handle recoverable failures and cooldown without disclosing sensitive inbox information.
4. **Verify.** Check purpose, address, digest, deadline and attempts. Consume the OTP and activate the account atomically, then issue a session. Make address changes and resend idempotent per operation. Invalidate the predecessor when a replacement is issued. The Google alternative follows its own identity flow.
5. **Recover.** Use a short-lived, single-use challenge with a separate purpose and a neutral request response. Revoke impacted sessions after the password changes. Require separate account-linking proof.

Initial defaults are **10 minutes** of validity, **60 seconds** before resend, and **5 failed attempts** per challenge. Use shared counters appropriate to replicas and layered limits per identity and request origin. Verify quota behavior and retry with controlled clocks and concurrent operations.

For password-only login, choose a minimum of 15 characters and allow passphrases of at least 64 characters, spaces and Unicode. Use a tested upper bound and check commonly compromised passwords through an approved privacy-preserving mechanism. Use the same policy for registration and reset. Update the screen 03 password hint to match the server policy. The OTP verifies the email at registration. [OWASP authentication guidance](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html#implement-proper-password-strength-controls)

Use a dedicated verified sender subdomain. Record the Resend-provided SPF and DKIM records and DMARC policy under Cloudflare DNS. Verify alignment and actual delivery in staging. If a future flow uses provider webhooks, verify signatures over the provider-required payload and enforce replay protection before side effects. Test Gmail, Outlook and relevant inboxes plus bounce/spam handling. [Resend domains](https://resend.com/docs/dashboard/domains/introduction) · [Resend idempotency](https://resend.com/docs/dashboard/emails/idempotency-keys) · [OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) · [OWASP Forgot Password](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html)

## Sessions and data controls

Use per-device sessions, short-lived access tokens, and rotated refresh tokens whose digests are stored server-side. Protect Android credentials with platform-backed private storage. Specify concurrent refresh, revoke and reuse behavior together. Logout revokes the session and isolates the account's private local data. Account deletion shows impact, requires final confirmation or re-verification, revokes sessions and clears included data and media with safe retries. If the client polls after revocation, authorize only status with a short-lived deletion receipt. Store the receipt digest and expose only job state until expiry. [Verification](quality.md)
