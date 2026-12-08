CREATE TABLE seporsee.assistant_conversations (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  mode text NOT NULL CHECK (mode IN ('consultation', 'comparison')),
  title text,
  scan_id uuid REFERENCES seporsee.scans (id) ON DELETE SET NULL,
  scan_revision integer CHECK (scan_revision IS NULL OR scan_revision >= 1),
  journal_entry_id uuid REFERENCES seporsee.journal_entries (id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX assistant_conversations_account
  ON seporsee.assistant_conversations (account_id, updated_at DESC, id DESC);

CREATE TABLE seporsee.assistant_messages (
  id uuid PRIMARY KEY,
  conversation_id uuid NOT NULL REFERENCES seporsee.assistant_conversations (id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('user', 'assistant')),
  mode text NOT NULL CHECK (mode IN ('consultation', 'comparison')),
  content text NOT NULL,
  structured_response jsonb CHECK (structured_response IS NULL OR jsonb_typeof(structured_response) = 'object'),
  citations jsonb NOT NULL DEFAULT '[]' CHECK (jsonb_typeof(citations) = 'array'),
  provider_meta jsonb CHECK (provider_meta IS NULL OR jsonb_typeof(provider_meta) = 'object'),
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX assistant_messages_conversation
  ON seporsee.assistant_messages (conversation_id, created_at ASC, id ASC);

CREATE TABLE seporsee.assistant_preference_proposals (
  id uuid PRIMARY KEY,
  account_id uuid NOT NULL REFERENCES seporsee.accounts (id) ON DELETE CASCADE,
  conversation_id uuid NOT NULL REFERENCES seporsee.assistant_conversations (id) ON DELETE CASCADE,
  preference_key text NOT NULL,
  proposed_value text NOT NULL,
  reason text NOT NULL,
  status text NOT NULL CHECK (status IN ('pending', 'confirmed', 'dismissed')),
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  resolved_at timestamptz
);

CREATE INDEX assistant_proposals_conversation
  ON seporsee.assistant_preference_proposals (account_id, conversation_id, created_at DESC);

REVOKE ALL ON TABLE
  seporsee.assistant_conversations,
  seporsee.assistant_messages,
  seporsee.assistant_preference_proposals
FROM PUBLIC;
