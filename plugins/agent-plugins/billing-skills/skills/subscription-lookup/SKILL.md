---
name: subscription-lookup
description: >-
  One subscription's record: plan, price, status, renewal date, scheduled cancellation,
  recent invoices and payments, health flags. Use for "tell me about SUB-…", "when does
  <customer> renew", "what plan is <customer> on". Not for invoice disputes (use
  invoice-investigator) or the renewal list (use renewals-this-week).
argument-hint: "[subscription ID or customer name]"
---

# Subscription Lookup

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Search_Customers` | Read | Step 1 |
| `ZohoBilling_List_all_Subscriptions` | Read | Step 1 |
| `ZohoBilling_Get_a_Subscription` | Read | Step 2 |
| `ZohoBilling_List_all_Invoices` | Read | Step 2 |
| `ZohoBilling_List_all_Payments` | Read | Step 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Step 1 — Resolve the subscription

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

- Numeric `subscription_id` → Step 2.
- `SUB-…` number → `List_all_Subscriptions`, match `subscription_number`:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "page": 1, "per_page": 200}}
```
- Customer name → `Search_Customers` (`results[].id`), then the same list call with `"customer_id": "<customer_id>"`; if several subscriptions, list them and ask which.
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<name>", "page": 1, "per_page": 25}}
```

## Step 2 — Fetch (in parallel)

1. `Get_a_Subscription` (`subscription`: `status`, `plan`, `current_term_ends_at`, `next_billing_at`, `auto_collect`, `scheduled_cancellation_date`, `customer_id`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<subscription_id>"}}
```
2. `List_all_Invoices`, latest 6 for this subscription:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"subscription_id": "<subscription_id>", "filter_by": "Status.All", "sort_column": "invoice_date", "page": 1, "per_page": 6}}
```
3. `List_all_Payments` for the customer:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "PaymentStatus.All"}}
```

## Output

```
Subscription — [Customer] · [SUB-XXXXX]
Plan:          [Plan] · $XX/[interval]
Status:        ACTIVE | TRIAL | PAST_DUE | NON_RENEWING | CANCELLED
Started:       [date] · Tenure X months
Next renewal:  [date] · Auto-collect Yes/No
LAST 6 INVOICES
  INV-XXXXX  [date]  $X,XXX  ✅ Paid | ❌ Overdue | ⚠ Partial
HEALTH: 🟢 No issues | ⚠ past due · cancels on [date] · partial payment · last paid X days ago
```

## Constraints

- NON_RENEWING: show the scheduled cancellation date prominently. Cancelled: show the cancellation date and reason if present.
- Not found: "Subscription [ID] not found — check the ID and try again".
- Propose-only: no subscription changes.
