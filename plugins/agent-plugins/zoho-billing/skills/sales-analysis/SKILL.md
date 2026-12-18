---
name: sales-analysis
description: >-
  Read-only Zoho Billing sales breakdown: top customers, best-selling items, plans and
  add-ons, sales by salesperson, and customer concentration (top 1/5/10 share),
  compared with the prior period. Use for "who are my top customers", "best-selling
  plans", "sales by salesperson", "customer concentration". Not for the overall
  business review (use business-performance), cash coming in (use cash-forecast) or
  who owes money (use chase-overdue-invoices).
argument-hint: "[organization] [this-month | last-3-months | last-12-months | <from> to <to>]"
---

# Sales Analysis

Read-only: never changes anything in Zoho Billing. Who buys, what sells, who sells it, and how much depends on a few customers, against the same-length period before.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Sales_by_Customer_Report` | Read | 2.1 |
| `ZohoBilling_Get_Sales_by_Item_Report` | Read | 2.2 |
| `ZohoBilling_Get_Sales_by_Plan_Report` | Read | 2.3 |
| `ZohoBilling_Get_Sales_by_Addon_Report` | Read | 2.4 |
| `ZohoBilling_Get_Sales_by_Salesperson_Report` | Read | 2.5 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

**Open**: "Here's what sold at <organization>, <CP> vs <PP>. This only reads."

## Workflow

### 1. Organization and periods

Id given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named org, else `is_default_org: true`. State name and `mode` (test/live) in one line. Keep `organization_id`, `currency_code`.

**CP** (current period): default the last 3 months (1st of the month two months ago → today); `this-month`, `last-12-months` or dates as asked. **PP**: the same number of days just before CP (for `this-month`: 1st of last month → same day number last month). "This year" or "year to date" → CP = start of the financial year → today, PP = the **same dates last year**, never the days just before. Say both in the opening line. A question about one report only ("sales by salesperson") runs only that call, CP and PP.

### 2. Reports (each twice: CP, then PP)

All take:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<start>", "to_date": "<end>", "sort_column": "<see below>", "sort_order": "D", "page": 1, "per_page": 25, "response_option": 1}}
```
Amounts are in the base currency and net of credit notes. `page_context.sum_columns` holds the period total; 25 rows are enough for a top 10, so do not page.

1. **Customers** — `ZohoBilling_Get_Sales_by_Customer_Report`, `sort_column` `sales`. Rows `sales[]`: `customer_name`, `customer_id`, `count` (invoices), `sales`. Total `sum_columns.sales`. Ignore the row's `currency_code` (customer's own currency).
2. **Items** — `ZohoBilling_Get_Sales_by_Item_Report`, `sort_column` `amount`, plus, inside `query_params`, `"group_by": [{"field": "none", "group": "report"}]`. Rows `sales_by_item[0].sales[]`: `item_name`, `quantity_sold`, `amount`. Empty → invoices do not use items; skip.
3. **Plans** — `ZohoBilling_Get_Sales_by_Plan_Report`, `sort_column` `amount`. Rows `sales[]`: `plan_name`, `quantity`, `amount`, `average_price`. Empty in CP and PP → no subscriptions; say so in one line and skip plans and add-ons.
4. **Add-ons** — `ZohoBilling_Get_Sales_by_Addon_Report`, `sort_column` `amount`. Rows `sales[]`: `addon_name`, `quantity`, `amount`.
5. **Salespeople** — `ZohoBilling_Get_Sales_by_Salesperson_Report`, `sort_column` `total_sales`. Rows `sales[]`: `salesperson_name` ("Others" = no salesperson on the invoice), `invoice_count`, `invoice_sales`, `cn_sales` (credit notes), `total_sales`. Only "Others" → "No salespeople are assigned to invoices", skip the section.

### 3. Compute

- **Share** = row ÷ period total. **Δ** = CP − PP and % (PP 0 → "new").
- **Concentration** (customers, CP): top 1, top 5 and top 10 share of total, and the same for PP. Guide ranges, not targets: top customer > 30% or top 5 > 60% is a dependence risk; a share rising period on period is worth a line.
- **Movers**: new in the CP top 10, dropped out of it (bought in PP, nothing or much less in CP: name them, they may be leaving), biggest rise and fall.
- **Items/plans**: top-item share > 60% = little diversification. Plan `average_price` falling while quantity rises = discounting.
- **Salespeople**: credit notes above 10% of a person's invoice sales is worth a line.

### 4. Page

Money in the org's currency (say once). Tables ≤ 5 short columns.

> **<organization> · <CP> vs <PP>** · Sales <total CP> (<Δ%>) across <invoices> invoices

1. Verdict line (biggest change and biggest risk).
2. **Top 10 customers**: `Customer | CP | Share | PP | Δ`, then "Top 1: n% · Top 5: n% · Top 10: n% (PP: …)".
3. **Best sellers**: top 5 items, top 5 plans, top 5 add-ons, each `Name | Qty | CP | Δ` (skip empty ones).
4. **By salesperson**: `Salesperson | Invoices | Sales | Credit notes | Δ`.
5. 3–5 findings, one action each, written as a request to type:

| If | Action |
|---|---|
| A top customer dropped or fell sharply | **"Show <customer>'s invoices and subscription"** (check-customer-account) |
| Concentration high or rising | Name the 2–3 customers to grow next from ranks 6–15 |
| A plan grows while others shrink | **"Which customers should upgrade?"** (renewals-and-upgrades) |
| A top customer has unpaid invoices | **"Who owes me the most?"** (chase-overdue-invoices) |

## Rules

- **Only live Zoho Billing data** from this conversation. Failed call → say so, skip that section; never use files, earlier runs or memory.
- At most 10 report calls (5 × CP/PP); reuse them for follow-ups.
- Name a partial current month "to date" and compare equal-length windows only.
