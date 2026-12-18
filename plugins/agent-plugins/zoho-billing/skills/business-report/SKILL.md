---
name: business-report
description: >-
  Financial report for owners and boards, for any period: sales, net revenue,
  collections, top customers, refunds, write-offs, DSO, money owed, expenses and
  subscription KPIs against last period and last year, with findings; then a
  presentation and email after approval. Use for "quarterly report", "monthly report",
  "board pack", "investor report". Not for a quick check (use business-performance).
argument-hint: "[organization] [last-quarter | Q2 FY2026-27 | last-month | last-year | year-to-date | 1 Jan to 30 Jun 2026]"
---

# Business Report

Three stages, each asked for separately: **report** (reads only), then **presentation**, then **email**. The presentation and the email are created or sent only after the user says yes to each.

## Tools

| Tool | Read/Write | Stage |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Sales_Summary_Report` | Read | 1 (sales billed) |
| `ZohoBilling_Get_Customer_Payments_Report` | Read | 1 (collected) |
| `ZohoBilling_Get_Refund_History_Report` | Read | 1 (refunds) |
| `ZohoBilling_Get_Credit_Note_Details_Report` | Read | 1 (credit notes) |
| `ZohoBilling_Get_Bad_Debt_Report` | Read | 1 (written off) |
| `ZohoBilling_Get_Recognized_Revenue_Report` | Read | 1 (revenue earned) |
| `ZohoBilling_Get_Sales_by_Customer_Report` | Read | 1 (top customers) |
| `ZohoBilling_Get_Sales_by_Item_Report`, `ZohoBilling_Get_Sales_by_Plan_Report` | Read | 1 (what sold) |
| `ZohoBilling_Get_Days_Sales_Outstanding_Report` | Read | 1 (DSO) |
| `ZohoBilling_Get_AR_Aging_Summary_Report` | Read | 1 (money owed at period end) |
| `ZohoBilling_Get_Expenses_by_Category_Report` | Read | 1 (expenses, if recorded) |
| `ZohoBilling_Get_Active_Customers_Report`, `ZohoBilling_Get_MRR_Report`, `ZohoBilling_Get_Churn_Breakdown_Report`, `ZohoBilling_Get_Net_Revenue_Retention_Rate_Report` | Read | 1 (subscriptions only) |
| `ZohoShow_getthemes`, `ZohoShow_createPresentation`, `ZohoShow_createSdkPresentationSlidesPopulate`, `ZohoShow_createSdkPresentationSlidesGenerate`, `ZohoShow_getSdkPresentationDataList` | **Write, after approval** (Zoho Show, optional) | 2 |
| `ZohoMail_send_mail` | **Write, after approval** (Zoho Mail, optional) | 3 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Calling Zoho Show, Zoho Mail and other connectors

All optional, usually separate connections. Other connectors are called by their own tool names and definitions. A product is **connected** if its tools are callable by name (`ZohoShow_<Name>`, `ZohoMail_<Name>`, maybe with a client prefix), or if a `ZohoMCP_listProducts` call on a Zoho connector lists `ZohoShow` / `ZohoMail` (then call through that connector's `ZohoMCP_executeTool` with that `service_name`). Their arguments aren't fixed here: fetch the schemas you need in one `ZohoMCP_getSchema` call (or read the tool definitions) first. A product that is not connected is never an error: use the fallback.

## Stage 1: Report (reads only)

### 1. Organization and period

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named one, else the only one, else ask which (list name and mode). State name and `mode` (test/live) in one line; keep `currency_code`, `fiscal_year_start_month`, `account_created_date`.

Period (default: the last **completed fiscal quarter**): quarters start at `fiscal_year_start_month` (e.g. `april` → Apr–Jun, Jul–Sep, Oct–Dec, Jan–Mar). It can come back as a number counted from 0 (0 = January, 3 = April; tested live 2026-12): convert it before working out quarters. Take the latest quarter whose last day is before today; the quarter before it is the comparison period. Label it, e.g. "Q2 FY2026-27 · 1 Jul – 30 Sep 2026". A month or year on request follows the same rule. Any other named period (dates, year to date, last 6 months) uses those dates up to today, compared with the same-length period just before; label it with its dates. If the period ends before `account_created_date`, say so and stop.

### 2. Reports (side by side)

Call every report in [report-calls.md](references/report-calls.md), side by side: sales billed, collected, refunds, credit notes, write-offs, top customers, what sold, DSO, money owed at period end, recognized revenue, expenses, subscriptions with NRR, and the net revenue figures for the comparison period and the same period last year. A failed report → say which and why, continue with the rest; never fill it in.

### 3. Show the report

```
<organization> (<mode>) · <period label> · <currency>
Billed <total_sales> (<±%> vs <C label> · <±%> vs <Y label>) · Credit notes <cn> · Refunds <refunds> · Net billed <total_sales − cn − refunds>
Collected <bcy_amount> (<±%> vs <C label> · <±%> vs <Y label>) · Revenue earned <Σ recognized_revenue> · Written off <writeoff>
DSO <n> days · Owed at <as_of_date>: <total> · overdue <total − current> (<share>%)
[MRR <first month's previous_mrr> → <last net_mrr> (<±%>) · ARR <last net_mrr × 12> · NRR <last month %> · GRR <last month %> · Active end of <first month> <n> → end of <last month> <n> · churn <avg %>/month]
```

Then sections, tables of at most 5 columns, numbers from Zoho unless marked "calculated". A figure shown twice (KPI line, a section, a slide) is the same number with the same start point; MRR growth is from the period's opening MRR (the first month's `previous_mrr`), not its first month's close:
1. **Billed vs collected by month**: `Month | Billed | Collected | % collected`; unapplied payments if > 0.
2. **Net revenue**: `Item | <period> | <C label> | <Y label>` for billed, credit notes, refunds, net billed, revenue earned (recognized) and written off; note credit notes not yet used (`bcy_balance`).
3. **Top customers**: top 10 (`Customer | Invoices | Sales | Share`) and the top-5 share.
4. **What sold**: top 10 items and, with subscriptions, top 10 plans.
5. **Money owed by age, as of <date>**: `Age | Amount | Share` (Not yet due, 1–30, 31–60, 61–90, 90+), then the top 5 overdue customers.
6. **Subscriptions** (if any): `Month | New | Expansion | Lost | Net new | MRR` (Lost = contraction + churn), NRR and GRR per month, activations vs cancellations, churn split chose to leave / failed payment.
7. **Expenses by category** (if any): `Category | Count | Amount | Share`.

Then 3 to 5 findings, one action each, only where the data shows it:

| If | Finding | Action (request to type) |
|---|---|---|
| One customer > 30% of sales | Depends on one customer | "Who are my top customers?" (sales-analysis) |
| Collected < 70% of billed with tax (`total_sales_with_tax`: payments include tax), or DSO > 60 | Sales not turning into cash | "Who owes me the most?" (chase-overdue-invoices) |
| > 30% of overdue is 90+ days | Old debt may not be paid | "Which invoices may never be paid?" (chase-overdue-invoices) |
| Unapplied payments > 0 | Balances look higher than they are | "Show money not applied to invoices" (unused-credits) |
| Refunds > 5% of billed | Refunds eating revenue | "Why are refunds up?" (refund-analysis) |
| Credit notes > 10% of billed, or net billed or revenue earned negative | Credits are cancelling out sales | "Show credit notes for <period>" (unused-credits) and check how credits are issued |
| Anything written off | Lost money | "Which invoices may never be paid?" (chase-overdue-invoices) |
| NRR under 100% | Existing customers spend less over time | "What's our NRR?" (subscription-metrics) |
| Net new MRR negative in any month | Losing recurring revenue | "Why did customers cancel?" (why-customers-cancel) |
| Billed or collected moved > 20% vs `<C>` or `<Y>` | Big change; name the month that drove it | — |
| One expense category > 40% | Cost concentrated | Review that category |

A comparison period of 0 → "none in <C label>", not a percentage. Order findings by money at stake, largest first, and open with a one-line verdict ("Billing fell, and credit notes cancelled out more than all new sales"). Do not add amounts in different currencies.

## Stage 2: Presentation (ask first)

Ask: "Create a presentation of this report?" Offer what is available, Zoho Show first; use the user's pick:
- **Zoho Show**, if connected (recommended).
- **Another connected presentation tool**, by name (e.g. Google Slides, PowerPoint, Canva).
- **A PowerPoint file**, if the client can create files; else the slide outline as text.

Then follow [presentation.md](references/presentation.md): show the slide outline, wait for yes, build it and report the link or file path. Use only numbers from Stage 1.

## Stage 3: Email (ask first)

Ask: "Email the report?" Offer what is available; use the user's pick: **Zoho Mail** (`ZohoMail_send_mail`, recommended) → another connected mail tool, by name (e.g. Gmail, Outlook) → a draft to copy. Ask for the recipients if not given; never guess an address.

Draft and show before sending:
- **Subject**: "<organization> · <period label> financial report"
- **Body**: greeting; one line on what it is; the KPI lines and top 3 findings; the presentation link (or "attached" / "presentation to follow"); "Prepared from Zoho Billing reports."; closing with the user's name if known.

If `mode` is test, say the figures come from a test organization. Send only after an explicit yes to the recipients, subject and body. Report sent or failed from the tool's reply; never claim it was sent otherwise. If Zoho Mail answers `USERNAME_NOT_SET`, the sending account has no display name: ask for one or for it to be set in Zoho Mail; never invent one.

## Rules

- Only Zoho Billing data from this conversation; never invent figures, charts or links.
- Reuse Stage 1 replies for follow-ups; do not fetch again.
- End with: organization, period, money-owed date, which reports loaded, the presentation link or file, and the email status.

## Known limits

Tested live: every Stage 1 call (test organizations, 2026-12, including credit notes, write-offs, recognized revenue and NRR), including a custom quarter for subscription reports; money owed returns `as_of_date` = `to_date` with `current` = not yet due; DSO `PreviousQuarter` returned Jul–Sep for an April fiscal year. Stages 2 and 3 depend on the connected tools.
