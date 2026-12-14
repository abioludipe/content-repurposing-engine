INSERT INTO content.brand_voice (name, description, dos, donts, banned_phrases, example_posts)
VALUES (
  'Practical Builder',
  $$Plain-spoken and practical, like a senior engineer explaining something to a smart friend who runs a small business. Confident but never hypey. Prefers a concrete example to an abstraction. Short sentences. UK English.$$,
  $$- Lead with the most useful point
- Use one concrete example, number or quote from the brief
- Keep sentences under 20 words
- Speak to "you"$$,
  $$- No buzzwords or hype
- No promises of guaranteed results
- No emojis
- Do not claim personal experience that is not in the brief$$,
  ARRAY['game-changer','unlock the power','delve','supercharge','revolutionary','in today''s fast-paced'],
  $$Most automations fail for a boring reason: nobody decided who owns them.
Fix that first. The tooling is the easy part.$$
);

INSERT INTO content.channels (channel, label, n_drafts, min_chars, max_chars, max_hashtags, requires_link, instructions) VALUES
('linkedin_post', 'LinkedIn post', 1, 600, 1500, 3, true,
 $$One post. Line 1 is a hook that stands alone (under 12 words). Then short paragraphs of one or two lines, with a blank line between them. Share one concrete insight from the brief rather than summarising everything. End with a question or a clear next step. Put the source URL, exactly as given, on its own line after that. Any hashtags go on the very last line.$$),
('newsletter_section', 'Newsletter section', 1, 700, 1600, 0, true,
 $$A newsletter section. First line: a headline of at most 8 words. Then a blank line. Then 120 to 220 words in two or three short paragraphs, plain language, written to "you". Finish with one line pointing to the source URL, exactly as given, for example "Read the full piece: <url>" or "Watch the video: <url>". No hashtags.$$),
('short_posts', 'Short posts', 3, 80, 280, 1, false,
 $$Three separate posts, each taking a different angle on the brief (an insight, a quote or number taken from the brief, a question). Each must stand alone and be under 280 characters. At most one hashtag in total across each post. No links.$$)
ON CONFLICT (channel) DO NOTHING;
