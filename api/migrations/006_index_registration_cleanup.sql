CREATE INDEX pending_registration_cleanup
  ON seporsee.pending_email_registrations (consent_accepted_at, id);
CREATE INDEX email_replacement_cleanup
  ON seporsee.email_registration_replacements (reserved_at, operation_id);
CREATE INDEX registration_rate_limit_cleanup
  ON seporsee.registration_rate_limits (window_started_at, origin_digest);
