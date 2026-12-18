---
name: retention-orchestrator
description: >-
  A retention or win-back offer (discount, pause, downgrade, follow-up) for each
  non-renewing or recently cancelled subscription, from the decision matrix. Use for
  "run retention", "what should we offer customers who are cancelling", "win back
  cancelled customers". Propose-only. Not for why customers left (use
  /billing-skills:churn-classifier).
---

# Retention Orchestrator

**Propose-only**: writes a Markdown report for human review. Never applies coupons, pauses, downgrades or any other change.

Only `churn-cohort-builder` calls Zoho Billing; later steps read its files. Do not repeat its calls.

**Running steps**: run each step that names another skill as that skill, with the Skill tool and its full name (`retention-agent:cancel-reason-classifier`, `retention-agent:churn-cohort-builder`, `retention-agent:offer-recommender`), not by reading its file or doing its work here.

## Setup

- Scope: both cohorts (pre-churn next 30 days, post-churn last 7 days) unless the user narrows it. Pass a user-given `organization_id` to the cohort builder.
- If `retention-runs/<DATE>/retention-proposals.md` exists, ask: overwrite or add a `-rerun-<n>` suffix.
- State the plan in one sentence, then start.

## Pipeline

| Step | Skill | Input → output (in `retention-runs/<DATE>/`) |
|---|---|---|
| 1 | `churn-cohort-builder` | Zoho reports → `cohort-<TYPE>.json`, org name/mode, counts, MRR |
| 2 | `cancel-reason-classifier` | `cohort-<TYPE>.json` → `cohort-<TYPE>-classified.json` |
| 3 | `offer-recommender` | `…-classified.json` → `cohort-<TYPE>-recommendations.json` |
| 4 | this skill | recommendations → `retention-proposals.md` |

Run steps 2–3 per non-empty cohort. Stop if: both cohorts are empty (write `empty-run.md` instead), unknown reasons exceed 10% and the taxonomy needs keywords, any `rule_index: -1`, or the YAML fails to parse.

## Step 4 — `retention-proposals.md`

```markdown
# Retention Proposals — <DATE>
Org: <name> (<mode>) · Propose-only, nothing has been changed

## Summary
- Pre-churn: N subs · <cur> X MRR at risk
- Post-churn: M subs · <cur> Y MRR lost
- Action mix: discount A · pause B · downgrade C · human_triage D · standard_offer E · accept F

## Pre-churn
### Discount (N)
#### 1. <Customer> · <subscription_number>
- Plan <plan> · MRR <mrr> · LTV <ltv> (<ltv_tier>) · Tenure <ltd>d (<ltd_tier>)
- Reason "<cancel_reason_raw>" → <bucket> (`<keyword>`)
- Offer: <action + params> · Rule #<rule_index>: <rationale>
- Approve / modify / reject: ☐
(then Pause, Downgrade, Human triage, Standard offer, Accept)

## Post-churn
(same structure)

## Notes
ltv/ltd_unavailable and mrr_unverified rows, unknown-reason rate, catch-all hit rate. All LTV = 0 → LTV data likely missing, not a matrix bug.
```

## Hand off

One message: link to the proposals file, cohort counts, action mix, one top observation. Stop; do not offer to execute any action.
