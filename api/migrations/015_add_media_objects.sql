CREATE TABLE seporsee.media_objects (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  purpose text NOT NULL CHECK (purpose IN ('scan_draft', 'journal_photo', 'journal_thumbnail')),
  scan_id uuid REFERENCES seporsee.scans (id) ON DELETE SET NULL,
  journal_entry_id uuid REFERENCES seporsee.journal_entries (id) ON DELETE SET NULL,
  object_key text NOT NULL UNIQUE,
  content_type text NOT NULL CHECK (content_type IN ('image/jpeg', 'image/png')),
  byte_size integer NOT NULL CHECK (byte_size > 0 AND byte_size <= 5242880),
  width integer NOT NULL CHECK (width BETWEEN 1 AND 4096),
  height integer NOT NULL CHECK (height BETWEEN 1 AND 4096),
  sha256 bytea NOT NULL CHECK (octet_length(sha256) = 32),
  state text NOT NULL CHECK (state IN ('active', 'expired', 'deleted')),
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at timestamptz NOT NULL,
  deleted_at timestamptz,
  cleanup_claimed_until timestamptz
);

CREATE INDEX media_account_entry
  ON seporsee.media_objects (account_id, journal_entry_id, created_at DESC);
CREATE INDEX media_cleanup_due
  ON seporsee.media_objects (expires_at, id) WHERE deleted_at IS NULL;

ALTER TABLE seporsee.journal_entries
  ADD COLUMN media_id uuid REFERENCES seporsee.media_objects (id) ON DELETE SET NULL,
  ADD COLUMN media_deleted_at timestamptz;

ALTER TABLE seporsee.account_deletions ADD COLUMN cleanup_claimed_until timestamptz;

REVOKE ALL ON TABLE seporsee.media_objects FROM PUBLIC;
