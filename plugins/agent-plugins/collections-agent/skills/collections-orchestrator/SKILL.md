---
name: collections-orchestrator
description: >-
  Collections review in Zoho Billing: collection health first (DSO, billed vs
  collected, overdue by age), then who to chase and, after approval, reminders. Use
  for "collections review", "month-end collections" or "how are collections and who
  should I chase". Not for only the numbers (collection-health), only the chase list or
  reminders (chase-overdue-invoices), write-off risk (/billing-skills:bad-debt-risk) or
  month-to-date vs last month (analyst-agent).
argument-hint: "[organization] [last-quarter | last-year]"
---

# Collections review

**Running steps**: run each step that names another skill as that skill, with the Skill tool and its full name (`collections-agent:chase-overdue-invoices`, `collections-agent:collection-health`), not by reading its file or doing its work here.

Runs two skills in order and passes results forward; it makes no Zoho calls of its own and repeats none.

**Important**: Steps 1-2 only read. Emails and automatic reminders go out only after an explicit yes, inside chase-overdue-invoices.

1. **Measure**: run `collection-health` for the organization and period given (default last quarter). Keep the organization (`organization_id`, `name`, `mode`, `currency_code`) and the full Step 2e AR aging summary reply.
2. **Decide**: nothing overdue → stop with "Nothing is overdue; no reminders needed." Otherwise end with "**<currency> <overdue>** is overdue. Want me to rank who to chase first?"
3. **Chase**: on yes, run `chase-overdue-invoices`, skipping its Step 1 and its AR aging summary call (reuse the Step 1 organization and the 2e reply, which used identical arguments); make only its Time to Pay call, then continue from its Step 3. Its approval rules apply unchanged.
4. **Close** in one line: what was sent (count and total), and "Run this again next month to see DSO move."

Never send anything not approved in this conversation, and never retry a failed send unprompted.
