---
name: cash-forecast
description: >-
  Read-only Zoho Billing cash forecast for the next 30/60/90 days: open invoices
  shifted by each customer's payment speed, plus upcoming renewals, per week and month
  with confidence, big items and risks. Use for "how much cash is coming in", "cash
  forecast", "cash flow next 90 days". Not for who to chase (use
  chase-overdue-invoices) or collection performance (use collection-performance).
argument-hint: "[organization] [30 | 60 | 90 days]"
---

# Cash Forecast

Read-only: never changes anything in Zoho Billing. Estimates when the money already invoiced, and the renewals already scheduled, will actually arrive. It does not include sales not yet invoiced.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | 2 |
| `ZohoBilling_Get_Time_to_Pay_Report` | Read | 3 |
| `ZohoBilling_Get_Upcoming_Renewal_Details_Report` | Read | 4 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

**Open**: "Here's the cash <organization> can expect over the next <N> days. This only reads." Horizon: 90 days unless asked.

## Workflow

### 1. Organization

Id given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named org, else `is_default_org: true`. State name and `mode` (test/live) in one line. Keep `organization_id`, `currency_code`.

### 2. Open invoices

`ZohoBilling_Get_AR_Aging_Details_Report` (`response_option` 3 fails here). Filtered by invoice date, it returns every unpaid invoice, both overdue and not yet due (a due-date filter drops invoices due after today; tested live 2026-12). Fetch the pages one at a time: parallel pages hit Zoho's per-minute limit (code 43):
```json
{"query_params": {"organization_id": "<org>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "sort_column": "balance", "sort_order": "D", "page": 1, "per_page": 200, "response_option": 1}}
```
Rows: `invoiceaging.group_list[0].group_list[]` (one per age bucket: "Current", "1 - 30 Days", …, "> 90 Days"), each with `group_list[]` invoices: `transaction_number`, `customer_name`, `customer_id`, `date` (invoice date), `due_date`, `balance`, `currency_code`, `age` (days overdue; empty when not due), `status`. Page while `page_context.has_more_page`. No rows → "Nothing is invoiced and unpaid", go to Step 4.

### 3. Each customer's payment speed

`ZohoBilling_Get_Time_to_Pay_Report`:
```json
{"query_params": {"organization_id": "<org>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200, "response_option": 1}}
```
Rows `time_to_pay[0].timetopay[]`: `customer_id`, `range_0-15`, `range_16-30`, `range_31-45`, `range_above45` — the % of the customer's paid invoices paid within each band of days. **Typical days to pay** = Σ(% × band midpoint 8, 23, 38, 60) ÷ 100. A customer with no row has no payment history: use the due date. Empty report → use due dates for everyone and lower confidence one level.

### 4. Upcoming renewals (subscriptions only)

`ZohoBilling_Get_Upcoming_Renewal_Details_Report` (`SubscriptionDate.NextThirtyDays` also works):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<tomorrow>", "to_date": "<today + horizon>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200, "response_option": 1}}
```
Rows `upcoming_renewal_details[0].subscriptions[]`: `renewal_date`, `upcoming_renewal_amount`, `customer_name`, `customer_id`, `subscription_number`, `plan_name`, `status` (`live`, `trial`, `future`, …), `payment_mode` (`auto_charge_disabled` = the customer pays the invoice by hand). Only each subscription's **next** renewal is listed; say that later renewals of monthly plans inside the horizon are not counted. Empty → "No renewals in the next <N> days" (or no subscriptions; say so in one line).

### 5. Expected date and confidence

| Item | Expected cash date | Confidence |
|---|---|---|
| Invoice not yet due, fast payer or no history | due date (or invoice `date` + typical days, if later) | High |
| Invoice not yet due, slow payer (typical > 30 days or `range_above45` ≥ 50%) | invoice `date` + typical days | Medium |
| Overdue 1–30 days | today + 7–14 days (later for slow payers) | Medium |
| Overdue 31–90 days | 31–60 days from now | Low |
| Overdue > 90 days | not counted; shown as a risk | — |
| Renewal, auto-charge, `live` | `renewal_date` | High |
| Renewal, `auto_charge_disabled` | `renewal_date` + customer's typical days (or 15) | Medium |
| Renewal of a `trial` or `future` subscription | `renewal_date`, only if it converts | Low |

Never add amounts in different currencies: invoices whose `currency_code` is not the org's are listed separately in their own currency. Renewal rows have no currency field (tested live 2026-12): if any aged invoice of that `customer_id` is in another currency, treat the renewal as that currency, list it separately, and say "renewal currency inferred from the customer's invoices"; otherwise assume the org's currency.

### 6. Page

Money in the org's currency (say once). Tables ≤ 5 short columns.

1. Verdict: "About <total> expected in the next 90 days, <high-confidence share>% of it fairly certain; the biggest risk is <…>."
2. **By week** (next 4 weeks) then **by month** (days 31–60, 61–90): `Window | Expected | High | Medium | Low`.
3. **Big items**: the 5 largest expected amounts — `Customer · invoice or plan · amount · expected date · confidence`.
4. **Risks** (only those present): overdue > 90 days left out (<amount>, <n> invoices); one customer > 25% of the 30-day total; slow payers holding large invoices; manual-pay renewals; trials counted; foreign-currency invoices.
5. 2–4 actions as requests to type: **"Who owes me the most?"** (chase-overdue-invoices) for overdue and slow payers; **"Which customers am I about to lose?"** (save-at-risk-customers) for renewals at risk; **"Show money not applied to invoices"** (unused-credits) when customers hold credits.

## Rules

- **Only live Zoho Billing data** from this conversation; never files, earlier runs or memory. Failed call → say so and forecast from what worked, with lower confidence.
- A forecast, not a promise: say the method in one line ("due dates shifted by each customer's past payment speed").
- At most 3 report calls plus paging; reuse them for follow-ups.
