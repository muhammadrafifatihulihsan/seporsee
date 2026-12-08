-- Satu sumber kebenaran hak akses minimum role runtime (migrasi 001-019).
-- Dipakai oleh `pnpm api:db:setup` pada lokal, mesin rekan tim, CI, staging, dan produksi.
GRANT USAGE ON SCHEMA seporsee TO {{RUNTIME_ROLE}};

-- Legal & akun
GRANT SELECT ON TABLE seporsee.legal_documents TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  seporsee.registration_rate_limits,
  seporsee.pending_email_registrations,
  seporsee.email_registration_replacements,
  seporsee.password_login_limits,
  seporsee.password_resets,
  seporsee.google_auth_challenges
TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT, DELETE ON TABLE seporsee.accounts, seporsee.auth_sessions TO {{RUNTIME_ROLE}};
GRANT UPDATE (
  nickname, focuses, allergies, explanation_style, show_home_summary, onboarding_step, password_hash
) ON TABLE seporsee.accounts TO {{RUNTIME_ROLE}};
GRANT UPDATE (access_digest, refresh_digest, access_expires_at, revoked_at)
  ON TABLE seporsee.auth_sessions TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT ON TABLE
  seporsee.account_legal_consents,
  seporsee.consumed_refresh_tokens,
  seporsee.auth_provider_identities
TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT, DELETE ON TABLE seporsee.account_deletions TO {{RUNTIME_ROLE}};
GRANT UPDATE (status, pending_media_keys, completed_at, cleanup_claimed_until)
  ON TABLE seporsee.account_deletions TO {{RUNTIME_ROLE}};

-- Katalog, pemindaian, jurnal & media
GRANT SELECT ON TABLE seporsee.catalog_sources, seporsee.food_catalog_items TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT ON TABLE seporsee.scans, seporsee.scan_revisions TO {{RUNTIME_ROLE}};
GRANT UPDATE (current_revision) ON TABLE seporsee.scans TO {{RUNTIME_ROLE}};
GRANT USAGE ON SEQUENCE seporsee.journal_change_seq TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT, DELETE ON TABLE seporsee.journal_entries TO {{RUNTIME_ROLE}};
GRANT UPDATE (
  entry_version, removed_at, scan_revision, meal_type, consumed_at,
  change_seq, updated_at, media_id, media_deleted_at
) ON TABLE seporsee.journal_entries TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT ON TABLE seporsee.journal_tombstones TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT ON TABLE seporsee.media_objects TO {{RUNTIME_ROLE}};
GRANT UPDATE (state, deleted_at, cleanup_claimed_until)
  ON TABLE seporsee.media_objects TO {{RUNTIME_ROLE}};

-- Pengetahuan RAG & asisten gizi
GRANT SELECT, INSERT, UPDATE ON TABLE
  seporsee.knowledge_documents,
  seporsee.knowledge_versions,
  seporsee.assistant_preference_proposals
TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE seporsee.assistant_conversations TO {{RUNTIME_ROLE}};
GRANT SELECT, INSERT ON TABLE
  seporsee.knowledge_pages,
  seporsee.knowledge_chunks,
  seporsee.assistant_messages
TO {{RUNTIME_ROLE}};
