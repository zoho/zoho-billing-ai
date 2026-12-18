---
name: recovery-strategy
description: "Internal step of recovery-agent: applies the decision matrix in config/recovery-matrix.yaml to the recovery cohort and adds one recovery action per lead or cart. Runs on recovery-cohort-builder output; no Zoho calls."
user-invocable: false
---

# Recovery Strategy

Buckets `lost_value` into `value_tiers` and `days_since_event` into `recency_tiers`, then walks `lost_opportunity_matrix` or `abandoned_cart_matrix` (by `source`) top to bottom; the first match wins and `match: {}` is the catch-all. No Zoho calls. Adds per row:

```json
{"recommendation": {"action": "email_with_discount", "params": {"discount_percent": 20, "coupon_duration_months": 3, "expiry_hours": 48}, "rationale": "...", "rule_index": 1, "value_tier": "high", "recency_tier": "recent"}}
```

Actions: `human_outreach`, `email_with_discount`, `email_reminder`, `email_sequence`, `accept`.

## Run

```bash
python <skills-path>/recovery-strategy/scripts/apply_recovery_matrix.py \
    --cohort <workspace>/recovery-runs/<DATE>/cohort-raw.json \
    --matrix <workspace>/config/recovery-matrix.yaml \
    --output <workspace>/recovery-runs/<DATE>/cohort-recommendations.json
```

## Checks

- Exit code 2 / any `rule_index: -1` → the matrix lacks a catch-all; stop and tell the user.
- `value_tier` or `recency_tier` `null` → normalization problem upstream.
- Missing `lost_value` → `0` (`low`); missing `days_since_event` → `recent`. The script warns on mixed currencies.

Return action counts and the output path.
