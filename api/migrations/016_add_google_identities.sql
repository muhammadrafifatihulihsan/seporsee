ALTER TABLE seporsee.accounts
  ALTER COLUMN password_hash DROP NOT NULL,
  DROP CONSTRAINT IF EXISTS accounts_password_hash_check,
  ADD CONSTRAINT accounts_password_hash_check
    CHECK (password_hash IS NULL OR password_hash LIKE '$argon2id$%');

CREATE TABLE seporsee.auth_provider_identities (
  provider text NOT NULL CHECK (provider = 'google'),
  provider_subject text NOT NULL CHECK (length(provider_subject) BETWEEN 1 AND 255),
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  email text NOT NULL,
  linked_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (provider, provider_subject),
  UNIQUE (account_id, provider)
);

CREATE TABLE seporsee.google_auth_challenges (
  id uuid PRIMARY KEY,
  nonce_digest bytea NOT NULL UNIQUE CHECK (octet_length(nonce_digest) = 32),
  expires_at timestamptz NOT NULL,
  consumed_at timestamptz
);

CREATE INDEX google_challenges_expiry ON seporsee.google_auth_challenges (expires_at);

REVOKE ALL ON TABLE seporsee.auth_provider_identities, seporsee.google_auth_challenges FROM PUBLIC;
