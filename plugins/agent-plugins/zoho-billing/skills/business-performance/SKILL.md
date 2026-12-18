---
name: business-performance
description: >-
  Read-only one-page Zoho Billing business review, with or without subscriptions: MRR,
  subscribers, churn, billed vs collected, money owed, or month-to-date vs last month
  by product and country. Use for "how is my business doing", "monthly business
  review", "weekly KPIs". Not for top customers (use sales-analysis), MRR/ARR/NRR (use
  subscription-metrics), who owes money (use chase-overdue-invoices) or a stakeholder
  deck (use business-report).
argument-hint: "[organization] [last-3-months | last-12-months | this-month | month-to-date]"
---

# Business Performance

Read-only: never changes anything in Zoho Billing. Checks first whether the business has subscriptions, then reports what changed with one action per finding.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Active_Customers_Report` | Read | 2.1 |
| `ZohoBilling_Get_MRR_Report` | Read | 2.2 (also gives ARR and NRR) |
| `ZohoBilling_Get_Churn_Breakdown_Report` | Read | 2.3 |
| `ZohoBilling_Get_AR_Aging_Summary_Report` | Read | 2.4 |
| `ZohoBilling_Get_Sales_Summary_Report` | Read | 2.5, 2B, MTD |
| `ZohoBilling_Get_Customer_Payments_Report` | Read | 2.6, MTD |
| `ZohoBilling_Get_Sales_by_Customer_Report` | Read | 2.7 |
| `ZohoBilling_Get_Sales_by_Item_Report` | Read | 2B (no subscriptions only) |
| `ZohoBilling_Get_Credit_Note_Details_Report` | Read | MTD |
| `ZohoBilling_Get_Subscriptions_Summary_Report` | Read | MTD (subscriptions only) |
| `ZohoBilling_Get_Refund_History_Report` | Read | MTD |
| `ZohoBilling_Get_Invoice_Details_Report` | Read | MTD |
| `ZohoBilling_Get_Productwise_Activations_Report` / `ZohoBilling_Get_Productwise_Cancellations_Report` | Read | MTD (subscriptions only) |
| `ZohoBilling_Get_Countrywise_Activations_Report` / `ZohoBilling_Get_Countrywise_Cancellations_Report` | Read | MTD (subscriptions only) |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | MTD (subscriptions only) |
| `ZohoBilling_Get_Renewal_Failure_Report` | Read | MTD (subscriptions only) |

Do not call the ARR, NRR, activations, user-churn or revenue-churn reports: their numbers are already in the replies above.

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Modes

- **Period review** (default): `last-3-months`, `last-12-months` or `this-month`. A "weekly" digest uses `this-month` (reports are monthly; say "month to date"). Steps 1–4 below.
- **Month-to-date vs the same days last month** ("month-to-date vs last month", "MoM so far", "same period last month"): do Step 1, then read [month-to-date.md](references/month-to-date.md) and follow it instead of Steps 2–4.

General questions ("what is NRR?", "what is a healthy churn rate?"): answer from [subscription-metrics.md](references/subscription-metrics.md) without calling Zoho Billing, then offer to check their numbers. Read that file only for such questions.

**Open**: "Here's how <organization> is doing over <period>. This only reads." **Close** with the Step 4 actions.

## Workflow

### 1. Organization

Id given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named org, else `is_default_org: true`. State name and `mode` (test/live) in one line. Lookup fails → report, stop. The organization record has `is_transaction_available: false` (`Get_an_Organization` returns it; tested live 2026-12) → no reports: say "<organization> has no transactions yet, so there is nothing to review", offer onboarding-guide, stop. Keep `organization_id`, `name`, `currency_code`.

### 2. Reports

**Period** `filter_by`: `SubscriptionDate.LastThreeMonths` (default), `SubscriptionDate.LastTwelveMonths`, or `SubscriptionDate.ThisMonth`. The current month is partial: label it "<Month> to date" and compare full months only.

Items 1–3 share these arguments:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastThreeMonths", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```

1. **Active customers first.** `data.active_customers_breakdown[]` per month: `activations`, `reactivations`, `cancellations`, `active_customers`. If `active_customers` is 0 every month and there are no activations, there are no subscriptions: go to **2B**.
2. **MRR.** `data.growth_mrr[]` per month: `previous_mrr`, `new_mrr`, `expansion_mrr`, `reactivation_mrr`, `contradiction_mrr` (contraction; ≤ 0), `churn_mrr` (≤ 0), `net_new`, `net_mrr`.
   - **Continuity:** Each month's `previous_mrr` must equal the prior month's `net_mrr`. A gap larger than `mrr_continuity_tolerance` for the organization's currency (`config/report-checks.yaml` ([../../config/report-checks.yaml](../../config/report-checks.yaml))) → one line: "⚠ MRR does not carry over from <month> to <month>: <gap>. Zoho's month-to-month figures don't add up here; growth across this gap is approximate." Never hide or smooth the gap.
   - `data.kpi_details.trends`: the `MOM` trend compares the latest MRR with the **first month of the period** (`date_range_formatted`), so say "since <month>", never "vs last month". With `SubscriptionDate.ThisMonth` the period is one month, so `MOM` is vs the previous month: say "vs <last month>" there; `YOY` is vs a year ago. From a zero or tiny base, give "up from <x> in <month>", not a %.
   - **ARR** = latest `net_mrr` × 12. **NRR** for the latest full month = (`previous_mrr` + `expansion_mrr` + `contradiction_mrr` + `churn_mrr`) ÷ `previous_mrr` (skip if `previous_mrr` is 0). One line only; trends, cohorts and quick ratio belong to subscription-metrics.
3. **Churn.** `data.churn_breakdown`: first list = voluntary churn % per month, second = involuntary (failed payments); `data.comparison_total` = total churn %.
4. **Money owed** (`response_option` 1; 3 fails here):
```json
{"query_params": {"organization_id": "<org>", "report_by": "customer", "show_by": "overdueamount", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "page": 1, "per_page": 25, "response_option": 1}}
```
   Read only `page_context.sum_columns`: `total`, `current` (not yet due), and over 90 days = the `amount` of the `sum_columns.intervals[]` entry whose `interval` is `days_above-90` (tested live 2026-12). Overdue = total − current. Ignore the customer rows.
5. **Sales billed** (all invoices, recurring and one-time):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<period start>", "to_date": "<today>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 3}}
```
   Read `page_context.sum_columns.total_sales`, `invoice_count`.
6. **Cash collected:** same as item 5 with `"filter_by": "PaymentDate.CustomDate"`. Read `page_context.sum_columns.bcy_amount` (collected) and `bcy_unused_amount` (received, not applied).
7. **Customer concentration** (summary only):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<period start>", "to_date": "<today>", "sort_column": "sales", "sort_order": "D", "page": 1, "per_page": 25, "response_option": 1}}
```
   Rows: `customer_name`, `sales` (base currency, net of credit notes; ignore the row's `currency_code`). Keep only the top 3 and their combined share of billed; one above 30% is a concentration risk.

### 2B. No subscriptions

Read [no-subscriptions.md](references/no-subscriptions.md) and follow it.

### 3. The page (subscriptions)

Money in the org's currency (say which once). Tables: at most 5 short columns.

**Verdict first**: one line, strongest positive and biggest risk.

> **<organization> · <first month> to <current month> to date**
> **MRR <net_mrr>** · <MOM>% since <first month> · <YOY>% vs a year ago · **ARR <ARR>** · **NRR <NRR>%** (<month>)

**Where MRR growth came from** (full months, ≤ 5 columns): `Month | New | Expansion | Lost | Net new` (Lost = contraction + churn). Mention reactivation under the table if meaningful.

**Subscribers:** "Active subscriptions: a → b → c · Activations about n a month · Cancellations about m a month."

**Churn:** "<total %> a month: <voluntary %> chose to leave, <involuntary %> failed payments." If involuntary is 0% with over 1,000 subscriptions, add: "0% from failed payments is unusual at this size; check failed payments are not recorded as cancellations."

**Billed and collected:** "<total_sales> invoiced across <invoice_count> invoices · <collected> collected (<%>)." If billed ≫ 3 × MRR, note large one-time income. If collected < 5% of a large billed amount, say payments may be recorded outside Zoho Billing. If `bcy_unused_amount` > 0, add "<x> received but not applied".

**Customers:** "Top 3: A · B · C = <n>% of billed." Detail lives in sales-analysis.

**Money owed:** "<total> owed · <overdue> overdue · <90+> over 90 days (<90+ ÷ overdue>% of overdue)."

**Guide ranges** (say "guide range", not target), a few words per number:

| Measure | Healthy | Watch |
|---|---|---|
| Monthly churn | < 3% | > 5% |
| Involuntary churn | < 1% | > 2% |
| NRR | ≥ 100% | < 90% |
| Overdue share of money owed | < 30% | > 50% |
| Net new MRR | positive every month | negative or falling 2 months running |

**Anomaly callouts** (⚠, at most 3): a full month where churn %, cancellations, activations or net new MRR moved more than 50% vs the previous full month, or a measure crossed into "Watch". Example: "⚠ Churn rose from 1.2% to 3.4% in Nov."

### 4. Findings and actions

3 to 5 findings, one sentence each, one action each, written as the exact request to type (fit the period to the data):

| If | Say | Action |
|---|---|---|
| New MRR is most of the growth | Growth depends on signups | **"Which trials are ending soon?"** (trial-conversions) |
| Expansion ≈ contraction, both > 0 | Upgrades cancelled out by downgrades (exactly equal every month may be data entry) | **"Show MRR movement for the last 6 months"** (subscription-metrics) |
| Churn MRR rising two full months | Losing more to cancellations | **"Why did customers cancel <month>?"** (why-customers-cancel) |
| Involuntary churn > 0 or NRR < 100% | Revenue leaking from the existing base | **"Which customers am I about to lose?"** (save-at-risk-customers) |
| Overdue large, or > a third is 90+ days | Cash stuck in unpaid invoices | **"Who owes me the most?"** (chase-overdue-invoices) |
| Received but not applied > 0 | Balances overstated | **"Show money not applied to invoices"** (unused-credits) |
| One customer > 30% of billed | Concentration risk | **"Who are my top customers?"** (sales-analysis) |
| Cancellations falling, activations steady | Retention improving | Keep doing what changed |

## Rules

- **Only live Zoho Billing data** from this conversation. Failed call → say so, skip that part; never use files, logs, earlier runs or memory.
- At most 7 report calls (subscriptions); reuse them for follow-ups.
- Never compare a partial month with a full month as equals. Use Zoho's numbers as given; ARR and NRR only by the formulas above.
- No data for a section (new org): "Not enough history yet", keep going.
