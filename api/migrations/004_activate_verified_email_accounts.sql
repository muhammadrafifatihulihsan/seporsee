ALTER TABLE seporsee.pending_email_registrations
  ADD COLUMN attempts smallint NOT NULL DEFAULT 0 CHECK (attempts BETWEEN 0 AND 5);

CREATE TABLE seporsee.accounts (
  id uuid PRIMARY KEY,
  email text NOT NULL,
  email_key text GENERATED ALWAYS AS (lower(email)) STORED UNIQUE,
  nickname text NOT NULL,
  password_hash text NOT NULL CHECK (password_hash LIKE '$argon2id$%'),
  email_verified_at timestamptz NOT NULL
);

CREATE TABLE seporsee.account_legal_consents (
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  kind text NOT NULL,
  version text NOT NULL,
  accepted_at timestamptz NOT NULL,
  PRIMARY KEY (account_id, kind, version),
  FOREIGN KEY (kind, version) REFERENCES seporsee.legal_documents (kind, version)
);

CREATE TABLE seporsee.auth_sessions (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  access_digest bytea NOT NULL UNIQUE CHECK (octet_length(access_digest) = 32),
  refresh_digest bytea NOT NULL UNIQUE CHECK (octet_length(refresh_digest) = 32),
  access_expires_at timestamptz NOT NULL,
  refresh_expires_at timestamptz NOT NULL CHECK (refresh_expires_at > access_expires_at)
);

REVOKE ALL ON TABLE seporsee.accounts, seporsee.account_legal_consents, seporsee.auth_sessions FROM PUBLIC;
