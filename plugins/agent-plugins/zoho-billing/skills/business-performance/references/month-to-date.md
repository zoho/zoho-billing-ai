# Business performance: month-to-date vs the same days last month

Read this only in the month-to-date mode. CP = current period, PP = prior period. Step 1 (organization) of SKILL.md is already done. Report calls below were tested live 2026-12; `response_option: 3` returns only `sum_columns` and `page_context.total`.

## Windows

```
cm_start = 1st of this month      cm_end = today
lm_start = 1st of last month      lm_end = same day number last month (capped at that month's last day)
```

Confirm once before any call: "Comparing **Dec 1–15** vs **Nov 1–15**. Different dates?" If custom windows differ in length, say so in the header. On day 1 both windows are single days; say so.

## Calls (each twice, CP then PP, unless noted)

1. **Billed:** `ZohoBilling_Get_Sales_Summary_Report`, SKILL.md item 5 with `from_date`/`to_date` = the window. `page_context.sum_columns.total_sales`, `invoice_count`.
2. **Credit notes:** `ZohoBilling_Get_Credit_Note_Details_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "CreditNotesDate.CustomDate", "from_date": "<start>", "to_date": "<end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 1}}
```
   `page_context.sum_columns.bcy_total`; rows under `creditnote_details[0].creditnotes` (`customer_name`, `bcy_total`).
3. **Collected:** `ZohoBilling_Get_Customer_Payments_Report`, SKILL.md item 6 with the window and `"response_option": 3` (no rows): `sum_columns.bcy_amount`, `page_context.total` = payment count.
4. **Refunds:** `ZohoBilling_Get_Refund_History_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "RefundDate.CustomDate", "from_date": "<start>", "to_date": "<end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 3}}
```
   `sum_columns.bcy_amount`, `page_context.total`.
5. **Still unpaid from the window:** `ZohoBilling_Get_Invoice_Details_Report` (totals only, no rows), issued invoices only. Without the status rule the totals include drafts and voids (tested live 2026-12):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "InvoiceDate.CustomDate", "from_date": "<start>", "to_date": "<end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 3, "rule": {"columns": [{"index": 1, "field": "status", "value": ["sent", "paid", "overdue", "partially_paid", "unpaid"], "comparator": "in", "group": "invoice"}], "criteria_string": "1"}}}
```
   `sum_columns.bcy_total`, `sum_columns.bcy_balance`.
6. **Subscriptions only** (skip all of these if SKILL.md 2.1 would find none; check with the CP call below: all zeros → no subscriptions, say so in one line):
   - `ZohoBilling_Get_Subscriptions_Summary_Report`, CP and PP:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<start>", "to_date": "<end>", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
     `data.rows[0]`: `activations`, `cancellations`, `customers`, `payment_failures`, `churn_percentage`. Ignore its `mrr` (0 on test orgs).
   - **By product and country**, CP and PP: `ZohoBilling_Get_Productwise_Activations_Report`, `..._Productwise_Cancellations_Report`, `..._Countrywise_Activations_Report`, `..._Countrywise_Cancellations_Report`, each with:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<start>", "to_date": "<end>", "group_by": [{"field": "month_start_time", "group": "report"}], "sort_column": "total", "sort_order": "D", "page": 1, "per_page": 100}}
```
     Rows in `data.activations[]` or `data.cancellations[]`: `name`, `total` (for the window). Ignore the top-level `data.total` array. Page while `has_more_page`.
   - **Payment failures**, CP and PP: `ZohoBilling_Get_Payment_Failures_Report`:
```json
{"query_params": {"organization_id": "<org>", "from_date": "<start>", "to_date": "<end>", "page": 1, "per_page": 200, "response_option": 1}}
```
     `page_context.total` = failures; per row in `payments[]`: customer, amount (`bcy_amount`), error (`gateway_error_code` or message; use the names the reply gives).
   - **Renewal failures**, CP only: `ZohoBilling_Get_Renewal_Failure_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<cm_start>", "to_date": "<cm_end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 100, "response_option": 1}}
```
     `renewal_failure_details[]`: `customer_name`, `subscription_number`, `invoice_amount`, `error_msg`, `renewal_failed_date`; `sum_columns.invoice_amount`.
   - `ZohoBilling_Get_MRR_Report` **once**, same JSON with `lm_start` to `cm_end`: `data.growth_mrr[]` gives last month's row and this month's (to date) `net_mrr`, `new_mrr`, `expansion_mrr`, `contradiction_mrr`, `churn_mrr`, `net_new`.
7. **Money owed now:** SKILL.md item 4 (a snapshot; no PP).

## Compute

| Metric | Formula |
|---|---|
| Net billed | billed as reported: `total_sales` is already net of credit notes (tested live 2026-12), so never subtract credit notes again |
| Credit note ratio | credit notes ÷ billed |
| Collection efficiency | collected ÷ billed (> 100% means prepayments or old invoices paid; note, not an error) |
| Avg invoice | billed ÷ invoice_count |
| Net collected, avg payment | collected − refunds; collected ÷ payment count |
| Unpaid share of the window | `bcy_balance` ÷ `bcy_total` (call 5 above); flag above 10% |
| Credit-note concentration | flag any customer above 20% of CP credit notes |
| ARPU | MRR ÷ active customers |
| Payment failure rate | failures ÷ (failures + payment count) |
| Net subscriber growth | activations − cancellations |
| Window churn | cancellations ÷ PP `customers`; label "<n>-day window", not monthly |
| Δ | CP − PP, and % (points for rates); a PP of 0 → "new", no % |

- **Products**: top 10 by CP activations: activations PP and CP, cancellations CP, net CP, net Δ vs PP. Top-product share = product 1 ÷ all CP activations. Flag net-negative products, activations down more than 20%, products new in CP.
- **Countries**: same, top 10 by CP activations + cancellations. Flag shrinking markets, new countries and "Others" above 15% (customers with no address).
- **Failures**: top 3 errors by count; customers failing more than once in CP (card update needed).
- **Renewal failures (CP)**: count, total `invoice_amount` at risk, top 5 customers: next month's involuntary churn if not fixed.

## Page

> **<organization> · <CP label> vs <PP label>**

Verdict line, then one table (≤ 5 columns): `Metric | <PP> | <CP> | Δ` for net billed, credit notes, collected, refunds, net collected, collection efficiency, invoices, unpaid share; for subscriptions add active customers, activations, cancellations, MRR (this month to date vs last month), ARPU, payment failures and failure rate. Then "Money owed now: <total> · <overdue> overdue."

For subscriptions, then (skip any block with no rows):
- **MRR movement (CP):** one line: new, expansion, reactivation, contraction, churned, net. All zero → skip.
- **Products** and **Countries:** a table each, `Name | Act PP | Act CP | Can CP | Net CP | Net Δ`, then the flags and "Top-product share: N% from <product>".
- **Payment failures:** top 3 errors; customers failing repeatedly.
- **Renewal failures this month:** "<n> renewals failed · <amount> at risk · <top 5 customers>", or "None."

**Cross-checks** (at most 3, only when the data shows them, 1–2 sentences with numbers):

| Pattern | Look for |
|---|---|
| Billing–collection gap | Billed up, collection efficiency down |
| MRR–revenue mismatch | MRR up, net billed down (credit notes, downgrades) |
| Activation–cash lag | Activations up, collected flat (trials or free plans) |
| Failures leading churn | Payment failures or renewal failures up → next month's involuntary churn |
| Concentration double risk | The top product is also net-negative or shrinking |
| ARPU shift | ARPU down while activations up (cheaper plans or discounts) |

Then 3–5 actions, each doable today and written as a request to type, using SKILL.md Step 4 (e.g. payment failures up → **"Which payments are failing?"** (failed-payments); refunds suspected → **"Any refund spikes?"** (refund-analysis); top items moved → **"Best-selling plans this month vs last"** (sales-analysis)).

Only if the user asks: save the page as `analysis-runs/<YYYY-MM-DD>/business-review.md` (ask before overwriting; offer `-v2`), or, if a visual widget tool is available, show a dashboard with KPI cards (net billed, collected, MRR with ▲/▼ vs PP), grouped bars CP vs PP, activations by product and by country, the top renewal failures and the cross-checks, all data inline (no live fetches).
