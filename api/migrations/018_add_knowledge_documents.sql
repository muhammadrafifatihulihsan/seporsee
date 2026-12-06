CREATE TABLE seporsee.knowledge_documents (
  id uuid PRIMARY KEY,
  slug text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9][a-z0-9-]{1,79}$'),
  title text NOT NULL,
  publisher text NOT NULL,
  reference_url text,
  license_note text,
  language text NOT NULL DEFAULT 'id',
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE seporsee.knowledge_versions (
  id uuid PRIMARY KEY,
  document_id uuid NOT NULL REFERENCES seporsee.knowledge_documents (id) ON DELETE CASCADE,
  version_label text NOT NULL CHECK (length(version_label) BETWEEN 1 AND 64),
  sha256 bytea NOT NULL CHECK (octet_length(sha256) = 32),
  page_count integer NOT NULL CHECK (page_count > 0),
  readable_page_count integer NOT NULL CHECK (readable_page_count >= 0 AND readable_page_count <= page_count),
  status text NOT NULL CHECK (status IN ('in_review', 'published', 'revoked')),
  review_notes text,
  reviewed_at timestamptz,
  published_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (document_id, version_label)
);

CREATE UNIQUE INDEX knowledge_one_published_version
  ON seporsee.knowledge_versions (document_id) WHERE status = 'published';

CREATE TABLE seporsee.knowledge_pages (
  version_id uuid NOT NULL REFERENCES seporsee.knowledge_versions (id) ON DELETE CASCADE,
  page_number integer NOT NULL CHECK (page_number >= 1),
  readable boolean NOT NULL,
  extracted_text text NOT NULL,
  char_count integer NOT NULL CHECK (char_count >= 0),
  PRIMARY KEY (version_id, page_number)
);

CREATE TABLE seporsee.knowledge_chunks (
  id uuid PRIMARY KEY,
  version_id uuid NOT NULL REFERENCES seporsee.knowledge_versions (id) ON DELETE CASCADE,
  page_number integer NOT NULL,
  chunk_index integer NOT NULL CHECK (chunk_index >= 0),
  citation_key text NOT NULL UNIQUE,
  content text NOT NULL,
  search_vector tsvector GENERATED ALWAYS AS (to_tsvector('simple', content)) STORED,
  FOREIGN KEY (version_id, page_number)
    REFERENCES seporsee.knowledge_pages (version_id, page_number) ON DELETE CASCADE
);

CREATE INDEX knowledge_chunks_search ON seporsee.knowledge_chunks USING GIN (search_vector);
CREATE INDEX knowledge_chunks_version_page ON seporsee.knowledge_chunks (version_id, page_number);

REVOKE ALL ON TABLE
  seporsee.knowledge_documents,
  seporsee.knowledge_versions,
  seporsee.knowledge_pages,
  seporsee.knowledge_chunks
FROM PUBLIC;
