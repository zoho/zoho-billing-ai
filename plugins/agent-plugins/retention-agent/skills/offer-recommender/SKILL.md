---
name: offer-recommender
description: "Internal step of retention-agent: applies the decision matrix in config/retention-matrix.yaml (pre_churn_matrix or win_back_matrix) to the classified cohort and adds one offer per subscription. Runs on cancel-reason-classifier output; no Zoho calls."
user-invocable: false
---

# Offer Recommender

Buckets `ltv` into `ltv_tiers` and `ltd` into `ltd_tiers`, then walks the matrix top to bottom; the first matching rule wins and `match: {}` is the catch-all. No Zoho calls. Adds per row:

```json
{"recommendation": {"action": "discount", "params": {"percent": 25, "duration_months": 3}, "rationale": "...", "rule_index": 0, "ltv_tier": "high", "ltd_tier": "veteran"}}
```

Actions: `discount`, `pause`, `downgrade`, `human_triage`, `standard_offer`, `accept` (unknown names from YAML pass through; flag them).

## Run (per classified cohort)

```bash
python <skills-path>/offer-recommender/scripts/apply_matrix.py \
    --cohort      <workspace>/retention-runs/<DATE>/cohort-<TYPE>-classified.json \
    --matrix      <workspace>/config/retention-matrix.yaml \
    --cohort-type <pre_churn|post_churn> \
    --output      <workspace>/retention-runs/<DATE>/cohort-<TYPE>-recommendations.json
```

## Checks

- Any `rule_index: -1` → the matrix lacks a catch-all; stop and tell the user.
- A spike in `human_triage` → a reason bucket the matrix does not cover.
- Missing LTV/LTD default to `0` (tiers `low` / `new`).

Return action counts and the output path.
