CREATE SEQUENCE seporsee.journal_change_seq;

ALTER TABLE seporsee.journal_entries
  ADD COLUMN change_seq bigint NOT NULL DEFAULT nextval('seporsee.journal_change_seq'),
  ADD COLUMN updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP;

CREATE INDEX journal_account_changes ON seporsee.journal_entries (account_id, change_seq);

CREATE TABLE seporsee.journal_tombstones (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  entry_id uuid NOT NULL,
  save_id uuid NOT NULL,
  change_seq bigint NOT NULL DEFAULT nextval('seporsee.journal_change_seq'),
  deleted_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (account_id, entry_id),
  UNIQUE (account_id, save_id)
);

CREATE INDEX journal_tombstones_account_changes ON seporsee.journal_tombstones (account_id, change_seq);

CREATE TABLE seporsee.account_deletions (
  id uuid PRIMARY KEY,
  account_id_hash bytea NOT NULL CHECK (octet_length(account_id_hash) = 32),
  receipt_digest bytea NOT NULL UNIQUE CHECK (octet_length(receipt_digest) = 32),
  status text NOT NULL CHECK (status IN ('pending', 'completed')),
  pending_media_keys text[] NOT NULL DEFAULT '{}',
  requested_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  completed_at timestamptz,
  expires_at timestamptz NOT NULL
);

CREATE INDEX account_deletions_expiry ON seporsee.account_deletions (expires_at);

REVOKE ALL ON TABLE seporsee.journal_tombstones, seporsee.account_deletions FROM PUBLIC;
REVOKE ALL ON SEQUENCE seporsee.journal_change_seq FROM PUBLIC;
