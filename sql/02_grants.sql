-- Run as an admin user: psql -U <admin> -d content -f sql/02_grants.sql
-- Replace the placeholder password before running. Never commit a real one.
CREATE ROLE n8n_content LOGIN PASSWORD 'CHOOSE_A_STRONG_PASSWORD';
GRANT USAGE ON SCHEMA content TO n8n_content;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA content TO n8n_content;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA content TO n8n_content;
