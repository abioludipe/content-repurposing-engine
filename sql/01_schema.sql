CREATE SCHEMA IF NOT EXISTS content;

CREATE TABLE IF NOT EXISTS content.sources (
  id         bigserial PRIMARY KEY,
  url        text NOT NULL UNIQUE,
  kind       text NOT NULL CHECK (kind IN ('youtube','article')),
  origin     text NOT NULL CHECK (origin IN ('form','rss')),
  title      text,
  author     text,
  angle      text,
  body_text  text,
  brief      jsonb,
  status     text NOT NULL DEFAULT 'new'
    CHECK (status IN ('new','ingested','needs_manual','drafting','drafted','needs_attention')),
  issue      text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_sources_status ON content.sources (status);

CREATE TABLE IF NOT EXISTS content.brand_voice (
  id             serial PRIMARY KEY,
  name           text NOT NULL,
  description    text NOT NULL,
  dos            text NOT NULL,
  donts          text NOT NULL,
  banned_phrases text[] NOT NULL DEFAULT '{}',
  example_posts  text,
  active         boolean NOT NULL DEFAULT true,
  created_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS content.channels (
  channel       text PRIMARY KEY,
  label         text NOT NULL,
  n_drafts      int NOT NULL DEFAULT 1,
  min_chars     int NOT NULL DEFAULT 1,
  max_chars     int NOT NULL,
  max_hashtags  int NOT NULL DEFAULT 0,
  requires_link boolean NOT NULL DEFAULT false,
  instructions  text NOT NULL,
  enabled       boolean NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS content.drafts (
  id            bigserial PRIMARY KEY,
  source_id     bigint NOT NULL REFERENCES content.sources(id),
  channel       text NOT NULL REFERENCES content.channels(channel),
  variant       int NOT NULL DEFAULT 1,
  voice_id      int REFERENCES content.brand_voice(id),
  status        text NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft','pending_review','approved','rejected','publishing','published','failed')),
  draft_text    text NOT NULL,
  final_text    text,
  was_edited    boolean,
  flags         text NOT NULL DEFAULT '',
  scheduled_for timestamptz,
  reviewer      text,
  review_notes  text,
  reviewed_at   timestamptz,
  published_at  timestamptz,
  post_ref      text,
  publish_error text,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (source_id, channel, variant)
);
CREATE INDEX IF NOT EXISTS ix_drafts_status ON content.drafts (status, scheduled_for);

CREATE TABLE IF NOT EXISTS content.settings (
  key   text PRIMARY KEY,
  value text NOT NULL
);
INSERT INTO content.settings (key, value) VALUES
  ('publish_mode', 'dry_run'),
  ('linkedin_author_urn', ''),
  ('linkedin_visibility', 'CONNECTIONS')
ON CONFLICT (key) DO NOTHING;

CREATE TABLE IF NOT EXISTS content.run_log (
  id            bigserial PRIMARY KEY,
  source_id     bigint,
  workflow      text NOT NULL,
  status        text NOT NULL,
  detail        text,
  execution_id  text,
  error_node    text,
  error_message text,
  finished_at   timestamptz NOT NULL DEFAULT now()
);
