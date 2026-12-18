---
name: cancel-reason-classifier
description: "Internal step of retention-agent: buckets each cohort row's cancel reason (price, feature_gap, temporary, quality, business_end, duplicate_account, unknown) with the taxonomy in config/retention-matrix.yaml. Runs on churn-cohort-builder output; no Zoho calls."
user-invocable: false
---

# Cancel Reason Classifier

Adds `cancel_reason_bucket` and `cancel_reason_match` (keyword hit; `null` for unknown) to each row, using `reason_taxonomy` in `config/retention-matrix.yaml`. Lower-cased keyword match, first bucket wins. No Zoho calls.

## Run (per non-empty cohort)

```bash
python <skills-path>/cancel-reason-classifier/scripts/classify_reason.py \
    --cohort  <workspace>/retention-runs/<DATE>/cohort-<TYPE>.json \
    --matrix  <workspace>/config/retention-matrix.yaml \
    --output  <workspace>/retention-runs/<DATE>/cohort-<TYPE>-classified.json
```

Prints per-bucket counts and up to 10 unknown examples.

## Unknowns

- ≤10% unknown: continue; the matrix has fallback rules.
- >10%: propose keywords to add to `reason_taxonomy` and re-run. Only if reasons are too varied for keywords, classify inline and set `cancel_reason_match: "llm_fallback"`.
- Missing or non-English reasons end up `unknown`; suggest localized keywords.

Return per-bucket counts and the output path.
