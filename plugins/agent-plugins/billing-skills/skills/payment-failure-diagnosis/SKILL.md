---
name: payment-failure-diagnosis
description: >-
  Why ONE customer's or subscription's payment failed, in plain English, with retry
  state and the fix. Use for "why did <customer>'s payment fail", "what does this
  decline mean". Not for all subscriptions in dunning (use dunning-agent), failure
  trends or expiring cards (use payment-intelligence-agent).
argument-hint: "[customer name or email, or an error code]"
---

# Payment Failure Diagnosis

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Search_Customers` | Read | 2 |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | 3 |
| `ZohoBilling_Get_Subscriptions_Dunning_Report` | Read | 3 |
| `ZohoBilling_Search_Error_Categories` | Read | 3 (error code given) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## 1. Organization

Call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` = its `organization_id`.

## 2. Customer

No argument → ask "Which customer or subscription should I diagnose?". Customer name or email → `ZohoBilling_Search_Customers`; take `results[].id` (ask if several match):

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<name>", "page": 1, "per_page": 25}}
```

Only an error code given → skip to the error-category lookup in step 3 and explain the code.

## 3. Failure details (in parallel)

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

## 4. Fix

| Cause | Fix |
|---|---|
| Expired / invalid card | Customer updates the card |
| Insufficient funds | Let the next retry run; offer a later date or smaller plan |
| Do not honour / generic decline | Customer calls their bank or adds another card |
| Authentication (3DS/SCA) | Customer completes verification |
| Lost, stolen, fraud | Do not retry; contact the customer another way |
| Gateway / processing error | Retry; not the customer's fault — check the gateway if it repeats |
| Not found | Show the raw code; escalate to payment operations |

## Output

```
Payment failure — <customer> · <subscription> · <plan> · <amount>
Last attempts: <date> <error code>: <message>  (up to 3)
Meaning: <plain English, with Zoho category if found>
Retry state: retry <n> · next retry <date>   (or "not in dunning")
Fix: 1. <action>  2. <fallback>  3. <escalate if still failing after next retry>
```

No failures and not in dunning → "No failed payments for <customer> in the last 90 days."

Read-only: never retries payments or changes subscriptions or cards.
