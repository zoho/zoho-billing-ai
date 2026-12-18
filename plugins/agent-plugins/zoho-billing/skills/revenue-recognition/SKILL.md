---
name: revenue-recognition
description: >-
  Month-end revenue recognition check (ASC 606 / IFRS 15): recognized vs deferred
  revenue, deferred roll-forward, concentration and timing anomalies, and a close
  checklist, for invoices and subscriptions. Use for "revenue recognition", "deferred
  revenue", "rev-rec close", "month-end close". Not for MRR or ARR (use
  subscription-metrics) or cash collection (use collection-performance).
argument-hint: "[period, e.g. 'last month' for month-end close]"
---

# Revenue Recognition

Month-end view for finance and controllers. Covers every transaction with a recognition rule, invoice or subscription, so it works for invoice-only businesses too. **Read-only**: no journal entries, no schedule changes.

## Tools

| Tool | Read or write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Recognized_Revenue_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Deferred_Revenue_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Revenue_Waterfall_Report` | Read | Fetch 3 |
| `ZohoBilling_Get_Deferred_Revenue_by_Customer_Report` | Read | Fetch 4 |
| `ZohoBilling_Get_Sales_Summary_Report` | Read | Fetch 5 |
| `ZohoBilling_Get_Recognized_Revenue_by_Customer_Report` | Read | Drill-down |
| `ZohoBilling_Get_Recognized_Revenue_Details_Report` | Read | Drill-down |
| `ZohoBilling_Get_Deferred_Revenue_Details_Report` | Read | Drill-down |
| `ZohoBilling_Get_Revenue_Waterfall_Details_Report` | Read | Drill-down |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Setup

**Organization:** ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
Keep `currency_code`; every amount below is shown in it. Thresholds: `config/report-checks.yaml` ([../../config/report-checks.yaml](../../config/report-checks.yaml)), section `revenue_recognition`; never hardcode them. Use the `review_balance` entry for the organization's currency (none → USD, and say so).
Default period: `PreviousMonth` (month-end close). For another month use `CustomDate` with `from_date`/`to_date`.

## Fetch (1–5 in parallel)

1 `ZohoBilling_Get_Recognized_Revenue_Report`, 2 `ZohoBilling_Get_Deferred_Revenue_Report`, 3 `ZohoBilling_Get_Revenue_Waterfall_Report` (no `group_by`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.PreviousMonth"}}
```
4 `ZohoBilling_Get_Deferred_Revenue_by_Customer_Report`: same plus `"page": 1, "per_page": 200`.

5 `ZohoBilling_Get_Sales_Summary_Report`: everything invoiced in the period, to tell "nothing billed" from "recognition not set up":
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.PreviousMonth", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 3}}
```

Keys: `recognized_revenue.recognized_revenue_breakdown[]` (`current_revenue`, `previous_deferred_revenue`, `recognized_revenue`), `deferred_revenue.deferred_revenue_breakdown[]`, `revenue_waterfall.summary[]` and `.month_wise_total` (`total_billed`, `recognized_revenue`, `deferred_revenue`), `data.deferred_revenue[]` (by customer), `sum_columns.total_sales`.

**Drill-down — only when a flag needs explaining or the user asks:**
- `ZohoBilling_Get_Recognized_Revenue_by_Customer_Report`: same JSON as 4 (`data.recognized_revenue[]`).
- `ZohoBilling_Get_Recognized_Revenue_Details_Report` / `ZohoBilling_Get_Deferred_Revenue_Details_Report` (`revenue_recognition_details[]`: `customer_name`, `transaction_number`, `item_name`, `entity_type`, `expected_recognized_month`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.PreviousMonth", "page": 1, "per_page": 200}}
```
- `ZohoBilling_Get_Revenue_Waterfall_Details_Report` (first day of each service-start month):
```json
{"query_params": {"organization_id": "<org>", "service_start_month_start_date": "<YYYY-MM-01>", "service_start_month_end_date": "<YYYY-MM-01>", "page": 1, "per_page": 200}}
```

Paginate while `page_context.has_more_page` is true.

## Output

```
Revenue Recognition Health — [Org] · [Period]
Billed this period:      <cur> XXX,XXX
Recognized this period:  <cur> XXX,XXX  (current <cur> XX,XXX + previously deferred <cur> XX,XXX)
Deferred (balance):      <cur> XXX,XXX
Deferred-to-recognized:  X.X×  [🟢 < building | 🟡 building–review: building up | 🔴 > review: check timing]

ROLL-FORWARD
  Opening deferred  <cur> XXX,XXX  + New bookings +<cur> XX,XXX  − Recognized −<cur> XX,XXX
  Closing deferred  <cur> XXX,XXX  (Δ vs last period)

ANOMALY FLAGS
  ⚠ [Customer]: <cur> XX,XXX deferred — over the concentration share of total deferred
  ⚠ Recognized revenue variance vs expected — investigate timing

MONTH-END CLOSE CHECKLIST
  ☐ Deferred balance reconciles to contract values
  ☐ No items recognized before delivery
  ☐ Deferred balances ≥ <cur> <review_balance> reviewed individually
  ☐ Closing balance matches next period's opening
```

## Constraints

- Always include the checklist. Concentration = one customer over `concentration_share` of total deferred. `<cur>` = the organization's `currency_code`.
- Closing ≠ opening + new − recognized: flag "⚠ Waterfall does not reconcile — manual review required".
- Recognized and deferred both 0 but sales billed > 0: say "Revenue recognition is not set up for these sales: <cur> X billed, none recognized or deferred. Turn it on in Settings → Module Settings → General → Revenue Recognition (it cannot be turned off once on)." Skip roll-forward and flags; keep the checklist.
- All three 0: "Nothing billed, recognized or deferred in this period."
- Deferred 0 but recognized > 0: "No deferred balance — all revenue recognized immediately (check deferred tracking is set on the items or plans that need it)."
- Read-only: no journal entries, no revenue schedule changes.
