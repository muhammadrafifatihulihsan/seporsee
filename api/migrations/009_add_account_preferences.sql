ALTER TABLE seporsee.accounts
  ADD COLUMN focuses text[] NOT NULL DEFAULT '{}',
  ADD COLUMN allergies jsonb NOT NULL DEFAULT '{"status":"unanswered"}'
    CHECK (jsonb_typeof(allergies) = 'object'
      AND COALESCE(allergies->>'status' IN ('unanswered', 'none', 'reported'), FALSE)),
  ADD COLUMN explanation_style text NOT NULL DEFAULT 'unset'
    CHECK (explanation_style IN ('unset', 'concise', 'detailed')),
  ADD COLUMN show_home_summary boolean NOT NULL DEFAULT FALSE,
  ADD COLUMN onboarding_step smallint NOT NULL DEFAULT 1 CHECK (onboarding_step BETWEEN 1 AND 4);
