---
name: recovery-orchestrator
description: >-
  Lost signups and abandoned carts from the last 7 days, ranked by lost value, with one
  recovery action each from the decision matrix. Use for "run recovery", "abandoned cart
  recovery", "who didn't finish signing up". Propose-only. Not for cancelled
  subscriptions (use retention-agent).
---

# Recovery Orchestrator

**Propose-only**: writes a Markdown report for human review. Never sends emails, creates coupons or changes records.

Only `recovery-cohort-builder` calls Zoho Billing; later steps read its files. Do not repeat its calls.

**Running steps**: run each step that names another skill as that skill, with the Skill tool and its full name (`recovery-agent:recovery-cohort-builder`, `recovery-agent:recovery-strategy`), not by reading its file or doing its work here.

## Pipeline

| Step | Skill | Input → output (in `recovery-runs/<DATE>/`) |
|---|---|---|
| 1 | `recovery-cohort-builder` | Zoho reports (last 7 days) → `cohort-raw.json`, org name/mode, counts, notes |
| 2 | `recovery-strategy` | `cohort-raw.json` → `cohort-recommendations.json` |
| 3 | this skill | recommendations → `proposal.md` |

Pass a user-given `organization_id` to step 1. If both sources are empty, tell the user and stop (no report). If step 2 exits with code 2 (no catch-all), stop and ask the user to add one to `config/recovery-matrix.yaml`.

## Step 3 — `proposal.md`

```markdown
# Recovery Proposal — <DATE>
Org: <name> (<mode>) · Window <FROM> → <TO> · Propose-only, nothing sent or changed

| Source | Records | Lost value |
|---|---|---|
| Lost opportunities | N | X |
| Abandoned carts | N | X |
| **Total** | **N** | **X** |

Action mix: human_outreach A · email_with_discount B · email_reminder C · email_sequence D · accept E
<notes from step 1, e.g. abandoned cart tracking off>

## Lost opportunities
### Human outreach — route to Sales now
| Customer | Email | Plan | Lost value | Days since | Route to | Contact within |
### Email with discount
| Customer | Email | Plan | Lost value | Days since | Discount | Expiry | Rationale |
### Sequence / reminder
| Customer | Email | Plan | Lost value | Days since | Action | Rationale |
### Accept
| Customer | Plan | Lost value | Rationale |

## Abandoned carts
(same sections; carts chose a plan and started checkout, so highest intent)

## Next steps
1. Sales: work `human_outreach` rows within the stated window.
2. Marketing: queue discount and sequence emails after confirming coupons exist.
3. Re-run in 48 hours; drop anyone who converted.
```

Omit empty sections. Flag if more than 50% of rows are `human_outreach` (value tiers may need tuning); if all are `accept`, say so as a healthy sign.

## Hand off

Confirm the three file paths and show the summary table. Stop; do not offer to send anything.
