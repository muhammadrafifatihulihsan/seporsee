CREATE TABLE seporsee.journal_entries (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  save_id uuid NOT NULL,
  request_digest bytea NOT NULL CHECK (octet_length(request_digest) = 32),
  scan_id uuid NOT NULL,
  scan_revision integer NOT NULL,
  meal_type text NOT NULL CHECK (meal_type IN ('breakfast', 'lunch', 'dinner', 'snack')),
  consumed_at timestamptz NOT NULL,
  saved_at timestamptz NOT NULL,
  photo_expires_at timestamptz NOT NULL CHECK (photo_expires_at = saved_at + INTERVAL '240 hours'),
  UNIQUE (account_id, save_id),
  FOREIGN KEY (scan_id, scan_revision) REFERENCES seporsee.scan_revisions (scan_id, revision)
);

CREATE INDEX journal_account_timeline ON seporsee.journal_entries (account_id, consumed_at DESC, id DESC);

REVOKE ALL ON TABLE seporsee.journal_entries FROM PUBLIC;
