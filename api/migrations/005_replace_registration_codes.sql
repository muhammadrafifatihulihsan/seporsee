ALTER TABLE seporsee.pending_email_registrations
  ADD COLUMN consent_accepted_at timestamptz;

UPDATE seporsee.pending_email_registrations SET consent_accepted_at = requested_at;

ALTER TABLE seporsee.pending_email_registrations
  ALTER COLUMN consent_accepted_at SET NOT NULL,
  ALTER COLUMN consent_accepted_at SET DEFAULT CURRENT_TIMESTAMP;

CREATE TABLE seporsee.email_registration_replacements (
  operation_id uuid PRIMARY KEY,
  predecessor_id uuid NOT NULL,
  replacement_id uuid NOT NULL UNIQUE,
  request_digest bytea NOT NULL CHECK (octet_length(request_digest) = 32),
  destination text NOT NULL CHECK (char_length(destination) BETWEEN 1 AND 254),
  destination_key text GENERATED ALWAYS AS (lower(destination)) STORED,
  reserved_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  state text NOT NULL DEFAULT 'sending' CHECK (state IN ('sending', 'completed', 'failed', 'conflict')),
  expires_at timestamptz,
  CHECK ((state = 'completed') = (expires_at IS NOT NULL))
);

CREATE UNIQUE INDEX email_replacement_pending_predecessor
  ON seporsee.email_registration_replacements (predecessor_id) WHERE state = 'sending';
CREATE UNIQUE INDEX email_replacement_pending_destination
  ON seporsee.email_registration_replacements (destination_key) WHERE state = 'sending';
CREATE INDEX email_replacement_destination_cooldown
  ON seporsee.email_registration_replacements (destination_key, reserved_at DESC);
CREATE INDEX email_replacement_predecessor_cooldown
  ON seporsee.email_registration_replacements (predecessor_id, reserved_at DESC);

REVOKE ALL ON TABLE seporsee.email_registration_replacements FROM PUBLIC;
