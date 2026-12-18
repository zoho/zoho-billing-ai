---
name: unused-credits
description: >-
  Put unused customer credits to work: finds money received or credited but not
  applied (excess payments, open credit notes, retainers, prepaid funds), matches it
  to open invoices, proposes each application and applies credit notes after approval.
  Use for "apply credit notes to invoices", "unapplied payments", "customer credits".
  Not for who owes money (use chase-overdue-invoices) or one customer's history (use
  check-customer-account).
argument-hint: "[organization] [customer]"
---

# Unused Credits

Finds credit that sits on customers' accounts while the same customers still show unpaid invoices, so balances and overdue lists look worse than they are. **Read-first**: it reads, shows a plan, and applies credit notes only after an explicit yes. Everything else is given as steps in Zoho Billing.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Customer_Balances_Report` | Read | 2, 7 |
| `ZohoBilling_Get_Customer_Payments_Report` | Read | 3a |
| `ZohoBilling_Get_Credit_Note_Details_Report` | Read | 3b |
| `ZohoBilling_Get_Retainer_Invoice_Details_Report` | Read | 3c |
| `ZohoBilling_Get_Prepaid_Funds_Details_Report` | Read | 3d |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | 4 |
| `ZohoBilling_Get_an_Invoice` | Read | 5 (invoices in another currency) |
| `ZohoBilling_Apply_Credits_to_an_Invoice` | Write, after approval | 6 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

**Open**: "Here's the money at <organization> that was received or credited but not applied. This only reads until you approve a change."

## Workflow

### 1. Organization

Id given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named org, else `is_default_org: true`. State name and `mode` (test/live) in one line. Keep `organization_id`, `currency_code`.

### 2. Who holds credit

`ZohoBilling_Get_Customer_Balances_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "page": 1, "per_page": 200, "response_option": 1}}
```
Rows `customerbalances[]`: `customer_name`, `customer_id`, `invoice_balance` (unpaid), `available_credits` (unapplied credit), `bcy_balance` (net). Page while `has_more_page`. Keep customers with `available_credits` > 0: **applicable now** if `invoice_balance` > 0, otherwise **credit with nothing to apply** (refund or keep for the next invoice). A customer was named → keep only that one. None anywhere → say so; still run 3c and 3d (retainers and prepaid funds are not in this number), then stop.

### 3. Where the credit comes from

All four take `"page": 1, "per_page": 200, "response_option": 1` and a 10-year window (`from_date` = today minus 10 years plus 1 day, `to_date` = today).

- **3a Excess payments** — `ZohoBilling_Get_Customer_Payments_Report` with `"filter_by": "PaymentDate.CustomDate", "group_by": [{"field": "none", "group": "report"}], "sort_column": "bcy_unused_amount", "sort_order": "D"`. Rows `customer_payments[0].customerpayments[]`: `payment_number`, `date`, `customer_id`, `amount`, `bcy_unused_amount`, `reference_number`, `invoice_numbers`. Keep `bcy_unused_amount` > 0; stop paging once rows reach 0. Total `sum_columns.bcy_unused_amount`.
- **3b Open credit notes** — `ZohoBilling_Get_Credit_Note_Details_Report` with `"filter_by": "CreditNotesDate.CustomDate", "group_by": [{"field": "none", "group": "report"}], "sort_column": "bcy_balance", "sort_order": "D"`. Rows `creditnote_details[0].creditnotes[]`: `creditnote_id`, `creditnote_number`, `status`, `date`, `customer_id`, `bcy_total`, `bcy_balance`. Keep `bcy_balance` > 0 and `status` `open` only: draft and void credit notes cannot be applied (tested live 2026-12).
- **3c Retainer payments** — `ZohoBilling_Get_Retainer_Invoice_Details_Report` with `"filter_by": "RetainerDate.CustomDate", "group_by": [{"field": "none", "group": "report"}]`. Columns: `retainerinvoice_number`, `customer_name`, `status`, `bcy_total`, `bcy_unused_retainer_payments`, under `retainerinvoice_details` (read the inner list if rows are nested). Keep unused > 0. An unused retainer payment can also appear in 3a as an excess payment: same customer and same amount → count it once, as the retainer (tested live 2026-12).
- **3d Prepaid funds** (subscriptions with prepaid plans or add-ons) — `ZohoBilling_Get_Prepaid_Funds_Details_Report` with `"filter_by": "SubscriptionDate.CustomDate"` and no `group_by`. Columns: `subscription_number`, `customer_name`, `prepaid_name`, `total_funds`, `used_funds`, `remaining_funds`, `end_date`. These are used up by usage, not applied to invoices: report `remaining_funds`, and flag funds ending within 30 days with a large remainder. Empty → skip silently.

If 2 shows credit that 3a–3c do not explain, say "<x> of credit for <customer> has no matching record here; check the customer's transactions" (check-customer-account).

### 4. Open invoices of those customers

`ZohoBilling_Get_AR_Aging_Details_Report` (`response_option` 3 fails here), filtered to the Step 2 customers with `invoice_balance` > 0 (at most 50 IDs per call; tested live 2026-12):
```json
{"query_params": {"organization_id": "<org>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "page": 1, "per_page": 50, "response_option": 1, "rule": {"columns": [{"index": 1, "field": "customer_id", "value": ["<customer_id>", "…"], "comparator": "in", "group": "report"}], "criteria_string": "1"}}}
```
Invoices at `invoiceaging.group_list[0].group_list[].group_list[]`: `id` (invoice_id), `transaction_number`, `customer_id`, `due_date`, `balance`, `currency_code`, `age`. Keep those of customers from Step 2. Rows come oldest first; page while `page_context.has_more_page`.

### 5. Proposal

Per customer, apply credit to the **oldest due invoice first**, never more than the invoice balance or the credit left; same currency only. An invoice whose `currency_code` differs from the organization's → `ZohoBilling_Get_an_Invoice` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"invoice_id": "<invoice_id>"}}` and use its `balance` in that currency; never estimate a conversion. More than 10 lines → show a per-customer summary first (`Customer | Credit | Unpaid | Can apply now`) with subtotals, and the lines below only for customers the user picks. Show:

> **<customer>** · credit <x> (excess payment <a> · credit notes <b> · retainer <c>) · unpaid <y>
> 1. CN-00012 → INV-000045 (due 3 Oct) · <amount>  ← can be applied here
> 2. Excess payment #7 → INV-000051 · <amount>  ← steps in Zoho Billing

Then totals: "<n> customers · <total> can be applied now · <z> credit with no invoice to apply (refund or keep)." Plus prepaid funds remaining, if any, as one line.

### 6. Apply (credit notes only, after approval)

Ask: "Apply the credit-note lines above? (yes / pick lines / no)". Without a clear yes, change nothing. For each approved line, `ZohoBilling_Apply_Credits_to_an_Invoice`:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"invoice_id": "<invoice id>"}, "body": {"apply_creditnotes": [{"creditnote_id": "<creditnote_id>", "amount_applied": <amount>}]}}
```
Report each result; on an error stop and show it. There is no tool to apply excess payments or retainer payments; give these steps instead: in Zoho Billing open **Invoices**, open the invoice, use **Apply Credits** (shown when the customer has credits available), enter the amount against the payment or retainer, and save.

### 7. Check

After applying, re-run Step 2 for the affected customers and show `available_credits` and `invoice_balance` before → after.

## Rules

- **Only live Zoho Billing data** from this conversation; never files, earlier runs or memory. Failed call → say so, skip that source.
- Every write is shown first and runs only after an explicit yes for those lines; never apply to a different customer's invoice; never refund (offer it as a manual step).
- Amounts in another currency are listed in their own currency and never added to base-currency totals.
