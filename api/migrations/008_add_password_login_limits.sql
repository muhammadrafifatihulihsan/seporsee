CREATE TABLE seporsee.password_login_limits (
  attempt_digest bytea PRIMARY KEY CHECK (octet_length(attempt_digest) = 32),
  window_started_at timestamptz NOT NULL,
  attempts smallint NOT NULL CHECK (attempts BETWEEN 1 AND 30)
);

CREATE INDEX password_login_limits_cleanup
  ON seporsee.password_login_limits (window_started_at, attempt_digest);
REVOKE ALL ON TABLE seporsee.password_login_limits FROM PUBLIC;
