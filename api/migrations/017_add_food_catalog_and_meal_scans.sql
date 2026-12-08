CREATE TABLE seporsee.catalog_sources (
  id uuid PRIMARY KEY,
  code text NOT NULL,
  version text NOT NULL,
  title text NOT NULL,
  publisher text NOT NULL,
  status text NOT NULL CHECK (status IN ('in_review', 'published', 'revoked')),
  published_at timestamptz,
  UNIQUE (code, version)
);

CREATE TABLE seporsee.food_catalog_items (
  id uuid PRIMARY KEY,
  source_id uuid NOT NULL REFERENCES seporsee.catalog_sources (id) ON DELETE CASCADE,
  food_code text NOT NULL,
  name text NOT NULL,
  aliases text[] NOT NULL DEFAULT '{}',
  search_aliases text NOT NULL DEFAULT '',
  preparation text NOT NULL
    CHECK (preparation IN ('raw', 'boiled', 'fried', 'grilled', 'sauteed', 'steamed', 'ready')),
  basis_grams numeric(8, 2) NOT NULL DEFAULT 100 CHECK (basis_grams > 0),
  edible_portion_ratio numeric(5, 4) NOT NULL DEFAULT 1.0
    CHECK (edible_portion_ratio > 0 AND edible_portion_ratio <= 1),
  default_serving_grams numeric(8, 2) NOT NULL CHECK (default_serving_grams > 0),
  energy_kcal numeric(8, 2),
  carbohydrate_g numeric(8, 2),
  protein_g numeric(8, 2),
  fat_g numeric(8, 2),
  fiber_g numeric(8, 2),
  sugar_g numeric(8, 2),
  sodium_mg numeric(8, 2),
  allergens text[] NOT NULL DEFAULT '{}',
  calculation_note text,
  search_vector tsvector GENERATED ALWAYS AS (
    to_tsvector('simple', name || ' ' || search_aliases || ' ' || preparation)
  ) STORED,
  UNIQUE (source_id, food_code)
);

CREATE INDEX food_catalog_search ON seporsee.food_catalog_items USING GIN (search_vector);
CREATE INDEX food_catalog_source_prep ON seporsee.food_catalog_items (source_id, preparation);

ALTER TABLE seporsee.scans
  DROP CONSTRAINT IF EXISTS scans_kind_check,
  ADD CONSTRAINT scans_kind_check CHECK (kind IN ('label', 'meal')),
  ADD COLUMN media_id uuid REFERENCES seporsee.media_objects (id) ON DELETE SET NULL;

ALTER TABLE seporsee.scan_revisions
  ALTER COLUMN label DROP NOT NULL,
  ADD COLUMN meal jsonb CHECK (meal IS NULL OR jsonb_typeof(meal) = 'object'),
  ADD COLUMN candidates jsonb CHECK (candidates IS NULL OR jsonb_typeof(candidates) = 'array'),
  ADD CONSTRAINT scan_revisions_kind_payload CHECK ((label IS NOT NULL) <> (meal IS NOT NULL));

REVOKE ALL ON TABLE seporsee.catalog_sources, seporsee.food_catalog_items FROM PUBLIC;
