---
name: collection-performance
description: >-
  How well a business collects money, by quarter or year: DSO, collection
  effectiveness, billed vs collected, overdue by age and collections by country, with
  a verdict. Read-only. Use for "collection health", "collections review", "what is
  our DSO", "how long do customers take to pay", "sales vs collections". Not for who
  to chase (use chase-overdue-invoices) or expected cash (use cash-forecast).
argument-hint: "[organization] [last-quarter | last-year]"
---

# Collection Performance

Not who to chase today, but how good the business is at turning sales into cash, and whether that is improving.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Days_Sales_Outstanding_Report` | Read | 2a |
| `ZohoBilling_Get_Collections_Effectiveness_Index_Report` | Read | 2b |
| `ZohoBilling_Get_Sales_Summary_Report` | Read | 2c, 2g |
| `ZohoBilling_Get_Customer_Payments_Report` | Read | 2d, 2g |
| `ZohoBilling_Get_AR_Aging_Summary_Report` | Read | 2e |
| `ZohoBilling_Get_Revenue_by_Country_Report` | Read | 2f |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

**Important**: Read-only. Never contacts customers or changes anything. Works the same for invoice-only and subscription businesses.

Arguments: `organization` (ID or name; default org), `period` = `last-quarter` (default) or `last-year`.

General questions ("what is a good DSO?", "how do I get paid faster?"): answer from [collection-metrics.md](references/collection-metrics.md) without calling Zoho Billing, then offer to check the user's numbers. Read that file only for such questions.

Open with: "Here's how well <organization> is collecting its money. This only reads." Close with the Step 4 actions.

## Workflow

### 1. Organization and period

Given an ID: `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments), the named org, else `is_default_org: true`. On failure, report it in one line and stop. Keep `organization_id`, `name`, `mode`, `currency_code`, `account_created_date`; state name and mode in one line.

Period: last quarter; for a year use the bracketed values below. Use the same period in 2a, 2c, 2d.

### 2. Reports (one call each; all take `organization_id` in `query_params`)

**2a. DSO**, `ZohoBilling_Get_Days_Sales_Outstanding_Report`:
```json
{"query_params": {"organization_id": "<organization_id>", "filter_by": "PreviousQuarter"}}
```
`filter_by` accepts only `PreviousMonth`, `PreviousQuarter` or `PreviousYear` (no current period, no custom dates). For "this month/quarter/year", use the latest complete period and label it, e.g. "DSO for last quarter (Jul–Sep); the report has no current-quarter figure". Comparing quarters: show `PreviousQuarter` only; a `PreviousMonth` figure next to it reads as the current quarter's and misleads. Read `data.kpi_details.kpi_value` (days) and `total_credit_sales`; ignore `data.days_sales_outstanding` (unreliable). No payments in 2d → DSO just equals the period length: show "No payments recorded in the period".

**DSO cross-check** (after 2c and 2e): owed at period end (2e `total`) ÷ billed in the period (2c, with tax) × days in the period. If Zoho's DSO and this differ by more than `dso_cross_check_factor` (`config/report-checks.yaml` ([../../config/report-checks.yaml](../../config/report-checks.yaml))), show both with "⚠ Zoho's DSO and owed ÷ sales disagree" and base the verdict on the higher one. Zoho's DSO of 0 for a month with money owed is never shown as 0 days.

**2b. Collection effectiveness**, `ZohoBilling_Get_Collections_Effectiveness_Index_Report` with `{"query_params": {"organization_id": "<organization_id>"}}`. Current month only: read `data.kpi_details.kpi_value` (%) and label it "<month> to date".

**2c. Sales billed**, `ZohoBilling_Get_Sales_Summary_Report`:
```json
{"query_params": {"organization_id": "<organization_id>", "filter_by": "TransactionDate.PreviousQuarter", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 3}}
```
(year: `TransactionDate.PreviousYear`, plus the same call with `TransactionDate.ThisYear`; if this year already billed more, say so under the verdict). Read `page_context.sum_columns.total_sales`, `total_sales_with_tax` and `invoice_count`.

**2d. Cash collected**, `ZohoBilling_Get_Customer_Payments_Report`: same shape as 2c with `"filter_by": "PaymentDate.PreviousQuarter"` (year: `PaymentDate.PreviousYear`). Read `page_context.sum_columns.bcy_amount` (collected, org currency), `bcy_unused_amount` (received, not applied) and `page_context.total` (payments).

**2g. Month by month** (quarter only): repeat 2c and 2d per month with `TransactionDate.CustomDate` / `PaymentDate.CustomDate` and that month's `from_date`/`to_date` (6 small calls).

**2e. Money owed and its age**, `ZohoBilling_Get_AR_Aging_Summary_Report`:
```json
{"query_params": {"organization_id": "<organization_id>", "report_by": "customer", "show_by": "overdueamount", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "sort_column": "total", "sort_order": "D", "page": 1, "per_page": 25, "response_option": 1}}
```
Keep exactly (`is_new_flow: true` ages from invoice date; `response_option` 3 fails; range ≤ 10 years). Read `page_context.sum_columns`: `total`, `current` (not yet due), `intervals` (`days_1-30` … `days_above-90`). Keep the top 5 inner `group_list` customer rows by `overdue` (`name`, `overdue`, `days_above-90`); over 25 customers → label them "among the 25 largest balances". Same call as chase-overdue-invoices Step 2: if that reply is already in this conversation, reuse it.

**2f. Collections by country**, `ZohoBilling_Get_Revenue_by_Country_Report`:
```json
{"query_params": {"organization_id": "<organization_id>", "from_date": "<first month, yyyy-mm>", "to_date": "<last month, yyyy-mm>", "page": 1, "per_page": 25, "response_option": 1, "sort_column": "total", "sort_order": "D"}}
```
`data.rows`: payments received per country per month plus a total. Keep the top 5.

### 3. One page

Compute only: **collection rate** = 2d ÷ 2c `total_sales_with_tax` (payments include tax, so compare like with like; if the field is missing, use `total_sales` and say so); **overdue** = owed − not yet due; **overdue share** = overdue ÷ owed; **old debt share** = 90+ ÷ overdue. Start with a one-line verdict: strongest point and biggest problem.

> **<organization> · <period>** (amounts in <currency>)
> - **DSO:** <n> days (guide: under 45 healthy · over 60 watch)
> - **Collection effectiveness:** <n>% in <month> to date (guide: over 80% · under 60% watch)
> - **Billed vs collected:** <sales> · <collected> · **<rate>% collected**
> - **Owed:** <total> · <overdue> overdue (<share>%) · <90+> over 90 days (<old share>% of overdue)
> - **Received, not yet applied:** <unused> (omit when 0)

Then: **Month by month** (quarter; `Month | Billed | Collected | %`, say improving or slipping); **Overdue by age** (`Bucket | Amount | Share`); **Who holds the overdue money** (top 5, `name · overdue · 90+ part`); **Where cash comes from** (top 5 countries; one line if only one).

Collection rate under 5% with over 50 invoices billed → first say payments may be recorded outside Zoho Billing.

### 4. Findings and actions (3 to 4, one action each, as numbered lines with the request to type)

| If | Finding | Action |
|---|---|---|
| DSO > 60 from Zoho's DSO (not only the cross-check) | Customers take too long to pay | Shorter terms and reminders before due: **"Remind customers automatically before the due date"** |
| Old debt share > 40% | Much overdue money is old | **"Who should I chase today?"**; for write-off risk **"Which invoices may never be paid?"** (both chase-overdue-invoices) |
| Collection rate < 70% and old debt share ≤ 40% | Recent sales are not turning into cash | Send payment links with invoices; if customers can't pay online yet, connect a payment gateway (Settings → Online Payments) |
| Effectiveness < 60% | Collectable money is not coming in | **"Send payment reminders to everyone who's overdue"** |
| Unapplied payments > 0 | Some balances look higher than they are | Apply those payments to their invoices |
| One country holds most cash | Collections depend on one market | Check payment options for other countries |
| All in guide ranges | Collections are healthy | Keep reminders automatic; review monthly |

Every finding must follow from a number on the page, one cause once: when old debt share > 40%, it explains a high cross-check DSO and a low collection rate, so give the old-debt row alone for them ("Zoho's DSO is <n> days, so recent invoices are paid quickly; old debt is the problem"). Never give generic advice (shorter terms, a gateway) that the numbers don't point to.

"Who should I chase today?" and "Send payment reminders" both open chase-overdue-invoices: suggest only one, and not both as a typed request and the closing question; when you end with the question below, the action names the customers and points to it. If the user asked for a collections review or also asked who to chase: nothing overdue → end with "Nothing is overdue; no reminders needed." Otherwise end with "Want me to rank who to chase first?" (the overdue amount is already on the page; don't repeat it) (chase-overdue-invoices, for this organization).

## Rules

- **Only live Zoho Billing data** from this conversation, never files or memory; if a call fails, say so and skip that part.
- No invoices and no payments in a period or month → "Not enough history yet"; never show 0 as a real DSO or rate (invoices with no payments is a real 0%). Period ended before `account_created_date` → say so and use this quarter.
- Tables: at most 5 short columns. Use Zoho's numbers as given; reuse calls for follow-ups.
- Overdue cannot be split by currency, salesperson or customer group; offer top customers via chase-overdue-invoices.
