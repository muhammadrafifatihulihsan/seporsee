# Security baseline

- Use least privilege and validate and normalize untrusted input on the server. Parameterize database access.
- Use a dedicated password hashing algorithm if password authentication is implemented. Design session and token handling for the chosen architecture.
- Keep secrets in environment variables or a secret manager. Keep real secrets, private keys, credentials, and customer data out of source control.
- Set explicit CORS origins when requests carry credentials. Rate-limit sensitive or abuse-prone endpoints. Keep stack traces, secrets, and infrastructure details out of client errors.
- Add appropriate audit logging for sensitive operations and review dependencies and licenses before release.
- Threat-model authentication, authorization, uploads, personal data, administration, and any payment workflows introduced later.

For the seporsee backend, use the planned [authentication](backend/auth.md) and [media retention](backend/storage.md) contracts. Confirm operational rate limits, audit access, and provider retention against the [backend release gates](backend/quality.md) before running a pilot with user data.
