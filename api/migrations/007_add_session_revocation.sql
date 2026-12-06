ALTER TABLE seporsee.auth_sessions ADD COLUMN revoked_at timestamptz;

CREATE TABLE seporsee.consumed_refresh_tokens (
  digest bytea PRIMARY KEY CHECK (octet_length(digest) = 32),
  session_id uuid NOT NULL REFERENCES seporsee.auth_sessions (id) ON DELETE CASCADE
);

CREATE INDEX consumed_refresh_session ON seporsee.consumed_refresh_tokens (session_id);
CREATE INDEX auth_sessions_account ON seporsee.auth_sessions (account_id);
REVOKE ALL ON TABLE seporsee.consumed_refresh_tokens FROM PUBLIC;
