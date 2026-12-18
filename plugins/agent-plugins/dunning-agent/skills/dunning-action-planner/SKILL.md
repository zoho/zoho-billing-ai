---
name: dunning-action-planner
user-invocable: false
description: >
  Internal step of dunning-agent: applies the error-code playbooks to the scored cohort
  from dunning-cohort-builder and returns one proposed action per subscription, a
  segment summary per error code and action metrics. Calls no tools; propose-only.
---

# Dunning Action Planner

Input: the cohort from dunning-cohort-builder. Calls no Zoho tools.

## Playbooks

Code not listed → `unknown` (flag "Error code not recognised"). Delay 0 = do not retry; the customer or support must act first.

| Error code | Root cause | Owner | Primary | Secondary | Retry delay (d) | Auto-recover | Escalate at retry ≥ | Incentive | Customer message |
|---|---|---|---|---|---|---|---|---|---|
| `card_expired` | Card past expiry | customer | send_card_update_request | escalate_to_support | 3 | no | 2 | — | Action required: update your payment method |
| `insufficient_funds` | Not enough funds | customer | retry_after_delay | offer_pause_or_downgrade | 7 | yes | 3 | 10% off on resume | We'll retry your payment shortly |
| `do_not_honor` | Bank declined (generic) | customer | send_card_update_request | escalate_to_support | 5 | no | 2 | — | Action required: update your payment method |
| `card_declined` | Bank declined (unspecified) | customer | send_card_update_request | offer_alternative_payment_method | 5 | no | 2 | — | Action required: update your payment method |
| `processing_error` | Transient gateway/network | auto | retry_immediately | retry_after_delay | 1 | yes | 4 | — | silent |
| `authentication_required` | 3DS / SCA needed | customer | send_authentication_link | request_new_payment_method | 2 | no | 2 | — | Action required: verify your payment |
| `invalid_card_number` | Number invalid / reissued | customer | send_card_update_request | escalate_to_support | 0 | no | 1 | — | Action required: update your payment method |
| `lost_card`, `stolen_card` | Card reported lost/stolen | support | escalate_to_support | request_new_payment_method | 0 | no | 1 | — | internal review |
| `fraud_suspected` | Flagged as fraud | support | manual_triage | contact_customer_via_alternate_channel | 0 | no | 1 | — | internal review |
| `transaction_not_permitted` | Card/account restriction | customer | request_alternative_payment_method | escalate_to_support | 0 | no | 1 | — | Your card can't be used — add a new payment method |
| `currency_not_supported` | Card can't pay in billing currency | support | review_billing_currency_config | request_alternative_payment_method | 0 | no | 1 | — | internal review |
| `unknown` | Not recognised / not returned | support | retry_after_delay | manual_triage | 3 | yes | 3 | — | We'll retry your payment shortly |

## Per subscription

- Copy owner, primary, secondary, delay, incentive, message from the playbook.
- `retry_number` ≥ escalate threshold → primary becomes `escalate_to_support`, flag ⚠.
- High-value → note ★ "personal outreach instead of automated message".
- Next suggested retry = today + delay (none if delay 0).
- ↻ = auto-recoverable and not escalated.

## Return to dunning-orchestrator

1. **Segments** (one row per error code, amount desc, totals row): Error code · Subs · Amount at risk · P0 · Avg LTV · Avg LTD · Owner · Primary action · Auto-recover.
2. **Action list** (P0→P3, then composite desc): Priority · Score · Subscription · Customer · Amount · LTV · LTD · Retry · Error code · Action · Notes (★ ⚠ ↻, "Do not retry" when delay 0).
3. **Metrics**: needs escalation; auto-recoverable (not escalated); customer-owned; support-owned; P0 ∩ high-value; amount auto-recoverable; amount needing manual action. If every subscription is P0, add "All dunning subscriptions are P0 — immediate triage required".

Propose-only: nothing is retried, emailed or changed.
