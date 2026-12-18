---
name: nrr-check
description: >-
  Net revenue retention vs SaaS benchmarks, with the expansion/contraction/churn bridge
  and retention cohorts. Use for "what's our NRR", "are we retaining revenue", "how
  sticky is our revenue", "retention cohorts". Not for MRR movement (use mrr-growth) or
  why customers left (use churn-classifier).
argument-hint: "[period — e.g. 'last 12 months' or 'this year']"
---

# NRR Check

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Net_Revenue_Retention_Rate_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Subscription_Retention_Rate_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Revenue_Retention_Cohort_Report` | Read | Fetch 3 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
Default period: `SubscriptionDate.LastTwelveMonths`. Allowed `filter_by` (prefix `SubscriptionDate.`): `ThisMonth`, `ThisQuarter`, `ThisYear`, `PreviousMonth`, `PreviousQuarter`, `PreviousYear`, `LastThreeMonths`, `LastTwelveMonths`, `CustomDate` (with `from_date`/`to_date`, `YYYY-MM-DD`).

## Fetch (in parallel)

1 and 2 (`Net_Revenue_Retention_Rate`, `Subscription_Retention_Rate`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastTwelveMonths", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
3. `Revenue_Retention_Cohort` (`no_of_months`: 6, 12, 18 or 24):
```json
{"query_params": {"organization_id": "<org>", "cohort_type": "relative", "no_of_months": 12}}
```

Read `data.net_revenue_retention_rate_breakdown[]` (`previous_mrr`, `expansion_mrr`, `contradiction_mrr` = contraction, `churn_mrr`, `net_revenue_retention_rate`, `gross_revenue_retention_rate`), `data.subscription_retention_rate[]`, and `data.revenue_retention_cohort` (rows per `data.cohort_months[]`).

## Output

1. **NRR: XX%** — 🟢 Best-in-class > 110% (expansion covers churn) · 🟡 Healthy 100–110% · 🔴 Leaking < 100%. Show GRR beside it.
2. **Bridge** — Starting MRR → +Expansion → −Contraction → −Churn → Ending MRR (from the NRR breakdown).
3. **Subscriber retention** — count-based rate next to NRR; a gap signals downgrades or ARPU compression.
4. **Weakest cohort** — acquisition month with the lowest retention %, one sentence on why if visible.

## Constraints

- NRR = (Starting + Expansion − Contraction − Churn) / Starting × 100; never conflate with GRR (excludes expansion).
- NRR > 150%: check for data anomalies before reporting. < 3 months of data: say "insufficient history — showing available period". Empty cohort data: skip section 4 with a note.
- Propose-only: no subscription changes.
