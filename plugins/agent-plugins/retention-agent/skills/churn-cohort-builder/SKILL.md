---
name: churn-cohort-builder
description: "Internal step of retention-agent: fetches non-renewing (pre-churn) and recently cancelled (post-churn) subscriptions and writes the normalized cohort JSON for cancel-reason-classifier. The only retention step that calls Zoho Billing."
user-invocable: false
---

# Churn Cohort Builder

- **Pre-churn**: non-renewing subscriptions (active, cancel at cycle end), next 30 days.
- **Post-churn**: subscriptions cancelled in the last 7 days (win-back).

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Non-Renewing_Subscriptions_Report` | Read | 2 (pre-churn) |
| `ZohoBilling_Get_Churned_Subscriptions_Report` | Read | 2 (post-churn) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Workflow

**1. Organization** — unless the user or orchestrator gave an `organization_id`, call `ZohoBilling_List_all_Organizations` (no arguments); use the org the user named, else `is_default_org: true`. State its `name` and `mode` (test/live) in one line. Keep `currency_code`.

**2. Pull reports** — both in parallel when both cohorts are in scope; paginate while `page_context.has_more_page` is `true`.

Pre-churn, `ZohoBilling_Get_Non-Renewing_Subscriptions_Report`:
```json
{"query_params": {"organization_id": "<organization_id>", "filter_by": "ScheduledCancelDate.NextThirtyDays", "page": 1, "per_page": 100}}
```
Post-churn, `ZohoBilling_Get_Churned_Subscriptions_Report`:
```json
{"query_params": {"organization_id": "<organization_id>", "filter_by": "CancelledDate.CustomDate", "from_date": "<today-7>", "to_date": "<today>", "page": 1, "per_page": 100}}
```

Rows are in `data.subscriptions`. The reports already carry the cancel reason, LTV and LTD; no other call is needed.

**3. Normalize** each row:

| Field | Source |
|---|---|
| `subscription_id`, `subscription_number`, `customer_id`, `customer_name`, `customer_email`, `plan_name` | same-named row fields |
| `mrr` | `amount`; for a non-monthly plan (cycle in `plan_name`) divide (annual ÷ 12, quarterly ÷ 3); if the cycle is unclear keep `amount` and set `mrr_unverified: true` |
| `currency` | org `currency_code` |
| `cancel_reason_raw` | `cancellation_reason`, `""` if absent |
| `cancellation_date` | `next_invoice_date` (pre-churn) or `cancelled_date` (post-churn) |
| `ltv` | `ltv` (string) as number; `0` + `ltv_unavailable: true` if missing |
| `ltd` | `ltd` (days, string) as number; `0` + `ltd_unavailable: true` if missing |
| `cohort` | `"pre_churn"` or `"post_churn"` |

Deduplicate by `subscription_id` (keep post-churn).

**4. Write** `<workspace>/retention-runs/<YYYY-MM-DD>/cohort-<pre_churn|post_churn>.json` (a JSON list). Return to the orchestrator: org name/mode, row count and total MRR per cohort, count of `ltv_unavailable` / `ltd_unavailable` / `mrr_unverified` rows. Empty cohort: say so; never widen the window without asking.
