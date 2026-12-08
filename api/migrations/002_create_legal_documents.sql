CREATE TABLE seporsee.legal_documents (
  kind text NOT NULL CHECK (kind IN ('terms', 'privacy')),
  version text NOT NULL CHECK (version ~ '^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$'),
  effective_on date NOT NULL CHECK (effective_on BETWEEN DATE '0001-01-01' AND DATE '9999-12-31'),
  title text NOT NULL CHECK (char_length(title) <= 200 AND btrim(title) <> ''),
  body text NOT NULL CHECK (char_length(body) <= 65536 AND btrim(body) <> ''),
  PRIMARY KEY (kind, version),
  UNIQUE (kind, effective_on)
);

REVOKE ALL ON TABLE seporsee.legal_documents FROM PUBLIC;
