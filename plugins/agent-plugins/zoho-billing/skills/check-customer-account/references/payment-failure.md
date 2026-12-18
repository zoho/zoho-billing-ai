# Payment failure — calls and fixes

Read only when diagnosing why a payment failed. Run the three calls in parallel (the last only when there is an error code or message).

`ZohoBilling_Get_Payment_Failures_Report` — last 90 days, every attempt, this customer only (rows in `payments[]`; show the latest 3):

```json
{"query_params": {"organization_id": "<org>", "from_date": "<today-90d>", "to_date": "<today>", "page": 1, "per_page": 25, "show_all_transactions": true, "rule": {"columns": [{"index": 1, "field": "customer_id", "value": ["<customer_id>"], "comparator": "in", "group": "report"}], "criteria_string": "1"}}}
```

`ZohoBilling_Get_Subscriptions_Dunning_Report` — current retry state (`subscriptions[]`: `subscription_number`, `plan_name`, `bcy_amount`, `retry_number`, `next_retry_at`, `gateway_error_code`, `gateway_error_message`):

```json
{"query_params": {"organization_id": "<org>", "filter_by": "RetryDate.ThisYear", "page": 1, "per_page": 25, "rule": {"columns": [{"index": 1, "field": "customer_id", "value": ["<customer_id>"], "comparator": "in", "group": "subscriptions"}], "criteria_string": "1"}}}
```

`ZohoBilling_Search_Error_Categories` — Zoho's category name for the error (`results[].text`):

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<error code or message>", "page": 1, "per_page": 25}}
```

## Fix

| Cause | Fix |
|---|---|
| Expired / invalid card | Customer updates the card |
| Insufficient funds | Let the next retry run; offer a later date or smaller plan |
| Do not honour / generic decline | Customer calls their bank or adds another card |
| Authentication (3DS/SCA) | Customer completes verification |
| Lost, stolen, fraud | Do not retry; contact the customer another way |
| Gateway / processing error | Retry; not the customer's fault — check the gateway if it repeats |
| Not found | Show the raw code; escalate to payment operations |

## Output block

```
Payment failure — <customer> · <subscription> · <plan> · <amount>
Last attempts: <date> <error code>: <message>  (up to 3)
Meaning: <plain English, with Zoho category if found>
Retry state: retry <n> · next retry <date>   (or "not in dunning")
Fix: 1. <action>  2. <fallback>  3. <escalate if still failing after next retry>
```

No failures and not in dunning → "No failed payments for <customer> in the last 90 days."

For every subscription failing payment across the org, or failure patterns, use **failed-payments** instead.
