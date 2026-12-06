CREATE TABLE seporsee.registration_rate_limits (
  origin_digest bytea PRIMARY KEY CHECK (octet_length(origin_digest) = 32),
  window_started_at timestamptz NOT NULL,
  attempts smallint NOT NULL CHECK (attempts BETWEEN 1 AND 6)
);

CREATE TABLE seporsee.pending_email_registrations (
  id uuid PRIMARY KEY,
  email text NOT NULL CHECK (char_length(email) BETWEEN 1 AND 254),
  email_key text GENERATED ALWAYS AS (lower(email)) STORED UNIQUE,
  nickname text NOT NULL CHECK (char_length(btrim(nickname)) BETWEEN 1 AND 100),
  password_hash text NOT NULL CHECK (password_hash LIKE '$argon2id$%'),
  terms_kind text GENERATED ALWAYS AS ('terms'::text) STORED,
  terms_version text NOT NULL,
  privacy_kind text GENERATED ALWAYS AS ('privacy'::text) STORED,
  privacy_version text NOT NULL,
  otp_digest bytea NOT NULL CHECK (octet_length(otp_digest) = 32),
  requested_at timestamptz NOT NULL,
  expires_at timestamptz NOT NULL CHECK (expires_at > requested_at),
  sent_at timestamptz,
  FOREIGN KEY (terms_kind, terms_version) REFERENCES seporsee.legal_documents (kind, version),
  FOREIGN KEY (privacy_kind, privacy_version) REFERENCES seporsee.legal_documents (kind, version)
);

REVOKE ALL ON TABLE seporsee.registration_rate_limits, seporsee.pending_email_registrations FROM PUBLIC;
