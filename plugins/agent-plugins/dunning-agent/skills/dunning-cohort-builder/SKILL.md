---
name: dunning-cohort-builder
user-invocable: false
description: >
  Internal step of dunning-agent: fetches every subscription in dunning for the period,
  scores each one (amount, LTV, lifetime, retries), assigns P0–P3 and groups the cohort
  by gateway error code for dunning-action-planner.
---

# Dunning Cohort Builder

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Subscriptions_Dunning_Report` | Read | 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## 1. Organization and period

Use the `organization_id` and period from dunning-orchestrator. Only if missing: call `ZohoBilling_List_all_Organizations` (no arguments); use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line.

Period: `RetryDate.ThisMonth` by default; any `RetryDate.*` value (`Today`, `ThisWeek`, `ThisQuarter`, `PreviousMonth`, …) or `RetryDate.CustomDate` with `from_date`/`to_date` (`YYYY-MM-DD`).

## 2. Fetch

`ZohoBilling_Get_Subscriptions_Dunning_Report`:

```json
{"query_params": {"organization_id": "<org>", "filter_by": "RetryDate.ThisMonth", "page": 1, "per_page": 200, "sort_column": "bcy_amount", "sort_order": "D", "response_option": 1}}
```

Rows: `subscriptions[]` with `subscription_number`, `customer_name`, `email`, `plan_name`, `product_name`, `bcy_amount`, `ltv`, `ltd` (days), `retry_number`, `next_retry_at`, `gateway_error_code`, `gateway_error_message`, `invoice_number`. Totals come from the report — do not add them up: `page_context.total` = subscriptions in dunning, `page_context.sum_columns.subscriptions.bcy_amount` = amount at risk. Paginate while `page_context.has_more_page` is `true`. Empty → "No subscriptions in dunning for <period>." and stop.

Normalise: error code lowercased, empty → `unknown`; empty message → "No error message returned"; missing numbers → 0.

## 3. Score

| Component | Weight | Score (0–100) |
|---|---|---|
| amount (`bcy_amount`) | 0.35 | value ÷ cohort max × 100 |
| LTV (`ltv`) | 0.30 | same |
| lifetime (`ltd`) | 0.20 | same |
| retries (`retry_number`) | 0.15 | same |

Composite = weighted sum, 1 decimal (a component whose cohort max is 0 scores 0).

High-value = `ltv` ≥ 5000 **or** `ltd` ≥ 365.

Tier (first match): **P0** composite ≥ 75, or `retry_number` ≥ 3 and high-value · **P1** ≥ 50 · **P2** ≥ 25 · **P3** otherwise.

## 4. Group

Per error code: distinct messages, count, sum `bcy_amount`, avg `ltv`, avg `ltd`, P0 count, high-value count, max retry, subscriptions by composite desc. Order groups by amount desc. Cohort summary: tier counts, high-value count, dominant error code and its share.

## Output (to dunning-action-planner)

One line: `<n> subscriptions · <amount> at risk · P0 <n> / P1 <n> / P2 <n> / P3 <n> · top error <code> (<pct>%)`, then the scored rows, groups and summary.
