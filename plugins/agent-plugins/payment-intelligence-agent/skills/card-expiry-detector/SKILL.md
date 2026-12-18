---
name: card-expiry-detector
user-invocable: false
description: >
  Internal step of payment-intelligence-agent: lists cards that expired last month or
  expire this or next month and segments each (expired, fails at renewal, expiring) for
  payment-intelligence-orchestrator.
---

# Card Expiry Detector

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 (only if no org given) |
| `ZohoBilling_Get_Card_Expiry_Report` | Read | 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## 1. Organization

Use the `organization_id` from the orchestrator. Only if missing: call `ZohoBilling_List_all_Organizations` (no arguments); use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line.

## 2. Fetch

Three calls side by side, `filter_by` = `Expired.LastMonth`, `Expiring.ThisMonth`, `Expiring.NextMonth`:

```json
{"query_params": {"organization_id": "<org>", "filter_by": "Expiring.ThisMonth", "page": 1, "per_page": 200, "response_option": 1}}
```

Rows in `card_expiry_reports[]`: `customer_name`, `email_id`, `subscription_number`, `plan_name`, `last_four_digits`, `expiry_month`, `expiry_year`, `next_renewal_date`, `amount`. Paginate while `page_context.has_more_page` is `true`.

## 3. Segment

Expiry date = last day of `expiry_month`/`expiry_year`. Segment (names from `config/decision-matrix.yaml` → `prevention_matrix.card_expiry`):

- `expired` — from `Expired.LastMonth`.
- `fails_at_renewal` — `next_renewal_date` is after the expiry date.
- `expiring` — everything else.

Mark high-value where `amount` ≥ `prevention_matrix.high_value_amount`.

## Return

Rows with segment, days until expiry (negative if expired), high-value flag; counts and amount per segment. Show cards only as `•••• <last_four_digits>`. Empty → "No cards expired last month or expire this or next month."
