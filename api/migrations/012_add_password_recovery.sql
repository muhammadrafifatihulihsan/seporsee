CREATE TABLE seporsee.password_resets (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  token_digest bytea NOT NULL UNIQUE CHECK (octet_length(token_digest) = 32),
  requested_at timestamptz NOT NULL,
  expires_at timestamptz NOT NULL CHECK (expires_at > requested_at),
  sent_at timestamptz,
  consumed_at timestamptz,
  lease_until timestamptz,
  delivery_attempts smallint NOT NULL DEFAULT 0 CHECK (delivery_attempts BETWEEN 0 AND 3)
);

CREATE INDEX password_reset_account ON seporsee.password_resets (account_id, requested_at DESC);
CREATE INDEX password_reset_expiry ON seporsee.password_resets (expires_at, id);
CREATE INDEX password_reset_delivery ON seporsee.password_resets (requested_at, id)
  WHERE sent_at IS NULL AND consumed_at IS NULL AND delivery_attempts < 3;
CREATE INDEX auth_session_expiry ON seporsee.auth_sessions (refresh_expires_at, id);

REVOKE ALL ON TABLE seporsee.password_resets FROM PUBLIC;
