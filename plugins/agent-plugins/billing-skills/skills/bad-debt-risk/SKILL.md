---
name: bad-debt-risk
description: >-
  Overdue invoices heading for write-off while a save is still possible, with a save
  action each. Use for "bad debt risk", "write-off risk", "which invoices won't get
  paid". Not for who to chase or the overdue list (use collections-agent).
---

# Bad Debt Risk

Read-only and propose-only: never create credit notes, write off invoices or contact customers.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Bad_Debt_Report` | Read | Fetch 3 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

## Fetch (in parallel)

1. `ZohoBilling_Get_AR_Aging_Details_Report`, every open invoice by age:
```json
{"query_params": {"organization_id": "<org>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDueDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "sort_column": "balance", "sort_order": "D", "page": 1, "per_page": 200, "response_option": 1}}
```
   Keep `is_new_flow: false` (else ages count from invoice date) and `response_option: 1` (3 fails). Buckets in `invoiceaging.group_list[0].group_list[]` (`interval`: `days_61-90`, `days_above-90`, …), invoices in each bucket's `group_list[]`: `transaction_number`, `customer_id`, `customer_name`, `amount`, `balance`, `currency_code`, `age` (days overdue). Use only the `days_61-90` and `days_above-90` buckets, plus `days_31-60` invoices of customers with payment failures. Paginate while `has_more_page`.
2. `ZohoBilling_Get_Payment_Failures_Report`, last 90 days (`payments[]`; count failures per customer):
```json
{"query_params": {"organization_id": "<org>", "from_date": "<today-90d>", "to_date": "<today>", "page": 1, "per_page": 200}}
```
3. `ZohoBilling_Get_Bad_Debt_Report`, written off this year (totals only; read `page_context.sum_columns.writeoff_bcyamount` and `page_context.total`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "WriteOffDate.ThisYear", "page": 1, "per_page": 25, "response_option": 3}}
```

## Risk score (higher = closer to write-off)

| Signal | Points |
|---|---|
| 90+ days overdue | +40 |
| 61–90 days overdue | +20 |
| 2+ payment failures for the customer in 90 days | +20 |
| 1 payment failure | +10 |
| Partly paid (`balance` < `amount`) | −15 |

Show invoices scoring ≥ 40 (High ≥ 50, else Medium). Save window ≈ 90 − `age` days (≤ 0: "Closing").

## Output

```
Bad Debt Risk — <org> · <date>
Written off this year: <currency> <amount> (<n> invoices)
At risk: <currency> <sum> across <N> invoices
 # | Customer | Invoice | Balance | Days | Risk | Save window
```
Save actions (propose-only): High → payment plan or partial-settlement offer, call the customer; Medium → payment plan or new due date. To send reminders, hand over to collections-agent ("Who should I chase today?").

- Never add amounts in different currencies; group by `currency_code` if mixed.
- None at risk: "No invoices at high write-off risk."
