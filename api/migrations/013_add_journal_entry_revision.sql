ALTER TABLE seporsee.journal_entries
  ADD COLUMN entry_version integer NOT NULL DEFAULT 1 CHECK (entry_version >= 1),
  ADD COLUMN removed_at timestamptz;
