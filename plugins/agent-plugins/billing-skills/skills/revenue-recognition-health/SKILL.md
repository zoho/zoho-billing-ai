---
name: revenue-recognition-health
description: >-
  Month-end ASC 606 / IFRS 15 check: recognized vs deferred revenue, deferred
  roll-forward, anomalies and a close checklist. Use for "revenue recognition",
  "deferred revenue", "rev-rec close". Not for MRR (use mrr-growth) or cash collection
  (use collections-agent).
argument-hint: "[period — e.g. 'last month' for month-end close]"
---

# Revenue Recognition Health

Notify-only health monitor for finance and controllers.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Recognized_Revenue_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Deferred_Revenue_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Revenue_Waterfall_Report` | Read | Fetch 3 |
| `ZohoBilling_Get_Deferred_Revenue_by_Customer_Report` | Read | Fetch 4 |
| `ZohoBilling_Get_Recognized_Revenue_by_Customer_Report` | Read | Drill-down |
| `ZohoBilling_Get_Recognized_Revenue_Details_Report` | Read | Drill-down |
| `ZohoBilling_Get_Deferred_Revenue_Details_Report` | Read | Drill-down |
| `ZohoBilling_Get_Revenue_Waterfall_Details_Report` | Read | Drill-down |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
Default period: `PreviousMonth` (month-end close).

## Fetch (1–4 in parallel)

1 `Recognized_Revenue`, 2 `Deferred_Revenue`, 3 `Revenue_Waterfall` (no `group_by`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.PreviousMonth"}}
```
4 `Deferred_Revenue_by_Customer`: same plus `"page": 1, "per_page": 200`.

Keys: `recognized_revenue.recognized_revenue_breakdown[]`, `deferred_revenue.deferred_revenue_breakdown[]`, `revenue_waterfall.summary[]` and `.month_wise_total`, `data.deferred_revenue[]` (by customer).

**Drill-down — only when a flag needs explaining or the user asks:**
- `Recognized_Revenue_by_Customer`: same JSON as 4 (`data.recognized_revenue[]`).
- `Recognized_Revenue_Details` / `Deferred_Revenue_Details` (`revenue_recognition_details[]`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.PreviousMonth", "page": 1, "per_page": 200}}
```
- `Revenue_Waterfall_Details` (first day of each service-start month):
```json
{"query_params": {"organization_id": "<org>", "service_start_month_start_date": "<YYYY-MM-01>", "service_start_month_end_date": "<YYYY-MM-01>", "page": 1, "per_page": 200}}
```

Paginate while `page_context.has_more_page` is true.

## Output

```
Revenue Recognition Health — [Period]
Recognized this period:  $XXX,XXX
Deferred (balance):      $XXX,XXX
Deferred-to-recognized:  X.X×  [🟢 < 1.5× | 🟡 1.5–3× building | 🔴 > 3× review timing]

ROLL-FORWARD
  Opening deferred  $XXX,XXX  + New bookings +$XX,XXX  − Recognized −$XX,XXX
  Closing deferred  $XXX,XXX  (Δ vs last period)

ANOMALY FLAGS
  ⚠ [Customer]: $XX,XXX deferred — > 20% of total deferred
  ⚠ Recognized revenue variance vs expected — investigate timing

MONTH-END CLOSE CHECKLIST
  ☐ Deferred balance reconciles to contract values
  ☐ No items recognized before delivery
  ☐ Deferred balances > $10,000 reviewed individually
  ☐ Closing balance matches next period's opening
```

## Constraints

- Always include the checklist. Concentration = one customer > 20% of total deferred.
- Closing ≠ opening + new − recognized: flag "⚠ Waterfall does not reconcile — manual review required".
- No deferred revenue: "No deferred balance — all revenue recognized immediately (check deferred tracking is enabled)."
- Propose-only: no journal entries, no revenue schedule changes.
