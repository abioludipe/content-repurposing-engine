-- Optional: a fake source with a known brief, used to test the drafting sub-workflow on its own.
INSERT INTO content.sources (url, kind, origin, title, author, body_text, brief, status)
VALUES (
  'https://example.com/test-article', 'article', 'form',
  'Why small teams should automate invoice matching', 'Test Author', 'Test body text.',
  '{"thesis":"Small finance teams lose hours every month matching invoices by hand, and a simple automated check catches most mismatches before they cause payment delays.",
    "audience":"small business owners and finance leads",
    "key_points":["Manual matching takes a finance team about 6 hours a week in this example",
                  "Most mismatches come from three causes: duplicate invoices, wrong purchase order numbers and rounding",
                  "A simple rule check catches 80% of them before payment",
                  "Humans should still approve anything the rules cannot explain"],
    "quotes":["Automation should remove the boring checking, not the final decision"],
    "takeaway":"Automate the checking, keep the approving."}'::jsonb,
  'ingested')
ON CONFLICT (url) DO NOTHING
RETURNING id;
