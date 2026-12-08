CREATE TABLE seporsee.scans (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  kind text NOT NULL CHECK (kind = 'label'),
  current_revision integer NOT NULL DEFAULT 1 CHECK (current_revision >= 1),
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX scans_account ON seporsee.scans (account_id, id);

CREATE TABLE seporsee.scan_revisions (
  scan_id uuid NOT NULL REFERENCES seporsee.scans (id) ON DELETE CASCADE,
  revision integer NOT NULL CHECK (revision >= 1),
  label jsonb NOT NULL CHECK (jsonb_typeof(label) = 'object'),
  result jsonb CHECK (jsonb_typeof(result) = 'object'),
  PRIMARY KEY (scan_id, revision)
);

REVOKE ALL ON TABLE seporsee.scans, seporsee.scan_revisions FROM PUBLIC;
