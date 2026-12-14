# Content Repurposing Engine (n8n)

Turn one YouTube video or blog article into a week of content: a LinkedIn post, a newsletter section and three short posts, written in a stored brand voice. Every draft waits for a person to approve it in a review sheet. Nothing is published without an explicit **Approved**, a due time, and (for LinkedIn) live mode switched on.

Built in n8n with PostgreSQL, OpenAI, Google Sheets, Gmail and Slack.

![Architecture](docs/architecture.png)

## What it does

1. **Ingest.** Paste a URL into a form, or let a schedule read an RSS or YouTube channel feed. The URL is checked, cleaned and registered once. Videos get a transcript, articles get their text extracted.
2. **Brief.** The model distils the source into a short brief: thesis, key points, exact quotes, takeaway. Quotes that do not appear in the source are dropped.
3. **Draft.** A reusable sub-workflow writes one channel's drafts from the brief. It is called three times (LinkedIn, newsletter, short posts) and the results are merged.
4. **Check.** Code, not the model, validates each draft: length, hashtags, banned phrases, links, quotes that must come from the brief, and any number over 10 that is not in the brief. Problems are written to a `flags` column, not hidden.
5. **Review.** Drafts land in a Google Sheet. The reviewer edits the text, sets Approved or Rejected, adds their name and an optional publish time.
6. **Publish.** A scheduled workflow claims due drafts and sends them by channel. It starts in **dry-run**, so nothing can post until you switch it on.

## Workflows

| # | Workflow | Trigger | Job |
|---|---|---|---|
| 0 | `Content – Error Handler` | Error Trigger | Logs failures to `run_log` and alerts Slack |
| 1 | `Content – Draft One Channel` | Called by 2 | Builds the prompt, writes drafts, validates, saves |
| 2 | `Content – Generate Drafts` | Called by 3 | Brief, three channel sub-workflows, merge, send to sheet |
| 3 | `Content – Ingest` | Form + every 2 hours | Register, fetch, extract, hand over to drafting |
| 4 | `Content – Review Sync` | Every 5 minutes + manual | Reads the sheet and records decisions |
| 5 | `Content – Publisher` | Every 10 minutes + manual | Claims due drafts and publishes by channel |

## Design notes

- **The database is the source of truth.** The sheet is only the review surface. A draft's status lives in Postgres: `draft → pending_review → approved → publishing → published` (or `rejected` / `failed`).
- **Safe re-runs.** A source can only be registered once (unique URL). Each stage claims its row with a guarded `UPDATE ... WHERE status = ...` before doing any work, so a repeated trigger cannot process or post the same thing twice.
- **Claim before publish.** The publisher sets a draft to `publishing` before sending. If a run crashes mid-post, the draft stays there for a person to check. A missed post is better than a double post.
- **Brief first.** Channel drafts are written from the validated brief, not the raw transcript. That keeps the facts traceable and the token cost down.
- **Sub-workflow with fan-out and merge.** One drafting sub-workflow serves three channels. A channel failing does not stop the others, and the result is reported per channel. In n8n v1 these branches run one after another inside a single execution, so the benefit is isolation and a clean Merge, not simultaneous speed.
- **Least privilege.** n8n connects with a database role that can select, insert and update, but not delete or alter anything.
- **Run log.** Every stage writes to `content.run_log`, including failures from the error workflow.

## Safety

- URLs pointing at localhost, internal names or raw IP addresses are dropped before any request is made.
- Source content is treated as untrusted data. The prompts tell the model to ignore instructions inside it.
- Quotes and numbers are checked against the brief. Unsupported ones are flagged for the reviewer.
- Human approval is required. Incomplete rows (no reviewer, empty text, bad date) are bounced back with a message in the status cell.
- Publishing is **dry-run by default**.
- No secrets in the workflow files. All keys are n8n credentials.

## Honest stand-ins

| Channel | What v1 does | Swap point |
|---|---|---|
| Newsletter section | Creates a **Gmail draft** (never sends) | `Create Gmail Draft` → your newsletter tool's API |
| Short posts | Posts to a **Slack channel** | `Post Short (Slack)` → X, Threads or Bluesky |
| LinkedIn post | Dry-run note in Slack; live path calls the LinkedIn Posts API | `LinkedIn Live?` branch |

The LinkedIn live path is built but has not been run against a real account in this repo's test pass. Test it with harmless text and `CONNECTIONS` visibility first.

## Setup

**Requirements:** n8n (self-hosted, Docker is fine), PostgreSQL, an OpenAI API key, a Google Cloud OAuth app (Sheets and Gmail), a Slack app with a bot token, and a Supadata API key for YouTube transcripts. A LinkedIn developer app is only needed for live posting.

1. **Database.** Create a database named `content`, then run the files in `sql/` in order:
   `01_schema.sql`, `02_grants.sql` (change the placeholder password first), `03_seed.sql`. Optionally run `04_test_source.sql` to test drafting on its own.
2. **Review sheet.** Create a Google Sheet with a tab named `Drafts` and this header row:
   `draft_id | source_title | source_url | channel | variant | draft_text | flags | status | scheduled_for | reviewer | notes | post_ref`.
   Format the `scheduled_for` column as **plain text**. Add a dropdown to `status`: `Pending, Approved, Rejected, Scheduled, Published, Failed, Add reviewer, Empty text, Check date`.
3. **Credentials** in n8n (names only; create your own):

   | Credential type | Used by |
   |---|---|
   | Postgres (role `n8n_content`) | all workflows |
   | OpenAI API | workflows 1 and 2 |
   | Google Sheets OAuth2 | workflows 2, 4, 5 |
   | Gmail OAuth2 | workflow 5 |
   | Slack API (bot token) | workflows 0, 2, 3, 5 |
   | Header Auth (`x-api-key`, your Supadata key) | workflow 3 |
   | LinkedIn OAuth2 (optional) | workflow 5, live mode only |

4. **Import the workflows in this order:** `00`, `01`, `02`, `03`, `04`, `05`. After importing, in each workflow:
   - Select your credentials on every node that shows a warning.
   - Replace `YOUR_GOOGLE_SHEET_ID` (Google Sheets nodes and the Slack message in `Notify Reviewer`) and `YOUR_SLACK_CHANNEL_ID` (Slack nodes).
   - **Re-select the sub-workflow** on every `Execute Workflow` node (`Draft LinkedIn`, `Draft Newsletter`, `Draft Short Posts` in workflow 2 pick workflow 01; `Start Drafting` in workflow 3 picks workflow 02). IDs change on import.
   - In **Settings**, set **Error Workflow** to `Content – Error Handler` on workflows 2, 3, 4 and 5.
   - In `Read Feed`, replace `YOUR_CHANNEL_ID` with a real feed URL, or leave the schedule off and use the form.
   - In `Create Gmail Draft` and the `Fetch Article` User-Agent header, replace `you@example.com`.
5. **Activate** workflows 2 to 5 when you are ready. The form lives at `/form/add-source` on your n8n URL.

### Going live with LinkedIn (optional)

1. Create the LinkedIn app and credential, and reconnect when the token expires.
2. Find your member ID, then set it in `content.settings` as `linkedin_author_urn`, and set `publish_mode` to `live`.
3. Keep `linkedin_visibility` at `CONNECTIONS` while testing.

## Known limits

- Videos longer than about 20 minutes need asynchronous transcripts, which v1 flags as `needs_manual` instead of handling.
- Source text is cut at 40,000 characters before the brief is written.
- Paywalled and JavaScript-only pages come back as "too little readable text".
- Form links use your n8n URL, so a localhost install is only reachable from that machine.
- LinkedIn tokens last about 60 days.

## Rights and compliance

The person running this is responsible for having the right to repurpose each source, for each platform's terms and API rules, and for any AI disclosure a platform expects. This is not legal advice.

## Repo layout

```
workflows/   six n8n workflow exports, sanitised
sql/         schema, grants, seed data, optional test source
docs/        screenshots
```
