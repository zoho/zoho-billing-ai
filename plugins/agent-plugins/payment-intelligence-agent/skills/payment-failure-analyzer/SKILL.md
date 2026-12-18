---
name: payment-failure-analyzer
user-invocable: false
description: >
  Internal step of payment-intelligence-agent: analyses renewal payment failures over a
  period by failure type and gateway, with the trend against the prior period, and flags
  systemic patterns for payment-intelligence-orchestrator.
---

# Payment Failure Analyzer

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 (only if no org given) |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | 2 |
| `ZohoBilling_Get_Payment_Failures_Summary_Report` | Read | 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## 1. Organization and period

Use the `organization_id` and period from the orchestrator. Only if missing: call `ZohoBilling_List_all_Organizations` (no arguments); use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. Default period: last 30 days.

## 2. Fetch (side by side)

**Failures in the period** — `ZohoBilling_Get_Payment_Failures_Report` (rows in `payments[]`; `page_context.total` = failures; paginate while `page_context.has_more_page`):

```json
{"query_params": {"organization_id": "<org>", "from_date": "<from>", "to_date": "<to>", "page": 1, "per_page": 200, "response_option": 1}}
```

Latest failed attempt per subscription by default; add `"show_all_transactions": true` only when the user wants every retry counted. Per row use the customer, subscription, amount (`bcy_amount`), gateway (`payment_gateway`) and error (`gateway_error_code` and message). Row field names were not confirmed live (test organizations had no failures); use the names the reply gives.

**Trend** — `ZohoBilling_Get_Payment_Failures_Summary_Report`, from the start of the prior period of equal length to `<to>` (`failures[]`: `date`, `total`; `total_count` = sum):

```json
{"query_params": {"organization_id": "<org>", "from_date": "<prior_from>", "to_date": "<to>", "group_by": "daily"}}
```

Use `"group_by": "monthly"` when the span exceeds 92 days. Trend = failures in the period vs the prior period: increasing / decreasing beyond `failure_patterns.trend_change_pct`, else stable.

## 3. Categorise

Read `config/decision-matrix.yaml` → `prevention_matrix.failure_patterns`. Failure type = first `classification` entry whose keyword appears in the lowercased error code or message, else `unknown`.

Per failure type and per gateway: failures, unique customers, amount, top 3 messages. **Systemic** = share ≥ `systemic_min_share_pct` or customers ≥ `systemic_min_customers`.

## Return

Overall failures and trend; table per failure type (Type · Failures · Customers · Amount · Share · Systemic · Top messages); table per gateway. Empty → "No payment failures between <from> and <to>."
