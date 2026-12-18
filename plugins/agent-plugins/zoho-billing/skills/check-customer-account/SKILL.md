---
name: check-customer-account
description: >-
  Check one customer's account or subscription: plan, renewal date, invoices, payments
  and credit notes, disputes, why a payment failed and the fix. Invoice-only too. Use
  for "customer lookup", "tell me about <customer>", "what plan is <customer> on",
  "customer says they paid". Not for overdue lists (use chase-overdue-invoices), all
  failing payments (use failed-payments) or changing a subscription (use
  manage-subscriptions).
argument-hint: "[customer name or email, SUB-/INV- number, or error code]"
---

# Check Customer Account

Everything about one customer: their subscriptions (if any), a single timeline of invoices, payments and credits, what is open, and, when a payment failed, why and how to fix it. Works the same for invoice-only customers: with no subscription, say "No subscriptions — invoice-only customer" in one line and skip the subscription parts. Read-only.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Search_Customers` | Read | 1 |
| `ZohoBilling_List_all_Subscriptions` | Read | 1–2 |
| `ZohoBilling_List_all_Invoices` | Read | 1–2 |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | 2 (fallback for invoices) |
| `ZohoBilling_Get_an_Invoice` | Read | 1, 3 |
| `ZohoBilling_Get_a_Customer` | Read | 2 |
| `ZohoBilling_List_all_Payments` | Read | 2 |
| `ZohoBilling_Get_a_Subscription` | Read | 2 |
| `ZohoBilling_Get_a_Credit_Note` | Read | 3 (optional) |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | 4 (failure) |
| `ZohoBilling_Get_Subscriptions_Dunning_Report` | Read | 4 (failure) |
| `ZohoBilling_Search_Error_Categories` | Read | 4 (failure) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Setup

**Organization:** ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

## 1. Resolve the customer

- Nothing given: ask "Which customer, subscription or invoice should I look up?"
- Numeric `subscription_id` → `Get_a_Subscription` first; take `customer_id` from it.
- `SUB-…` number → `List_all_Subscriptions` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "page": 1, "per_page": 200}}`; match `subscription_number` (paginate).
- `INV-…` number → `List_all_Invoices` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<INV-number>", "page": 1, "per_page": 25}}`, then `Get_an_Invoice` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"invoice_id": "<invoice_id>"}}`; take `customer_id`. Not found: "Invoice [ID] not found — check the number."
- Name or email → `Search_Customers` (`results[]`: `id`, `text`, `email`); several matches: ask which. It matches only the start of a name (tested live 2026-12). No match → retry once with a shorter start (the first word, or its first few letters; for an email, the part before `@`), then show what was found and confirm the customer before going on; never pick a near match silently.
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<name or email>", "page": 1, "per_page": 25}}
```
- Only an error code given → go straight to step 4 and explain the code.

## 2. Fetch (in parallel)

A narrow question gets only its calls: "what plan is <customer> on" or "when do they renew" → call 2 alone and answer with plan, status, amount and next renewal (several subscriptions → list them one line each, no question). The full set is for "tell me about <customer>", a lookup or "they say they paid".

1. `Get_a_Customer` (`outstanding_receivable_amount`, `unused_credits_receivable_amount`, `payment_terms_label`): `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"customer_id": "<customer_id>"}}`
2. `List_all_Subscriptions` for the customer: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "SubscriptionStatus.All", "page": 1, "per_page": 25}}`
3. `List_all_Invoices` for the customer (paginate while `page_context.has_more_page`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "Status.All", "sort_column": "invoice_date", "page": 1, "per_page": 50}}
```
   **If Zoho refuses** a `List_all_Invoices` call filtered by `customer_id`, `search_text` or `invoice_number_contains` with code 1000 "Plain Query Usage Not allowed" (some Zoho builds; tested live 2026-12), use `ZohoBilling_Get_AR_Aging_Details_Report` with `{"query_params": {"organization_id": "<org>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "page": 1, "per_page": 25, "rule": {"columns": [{"index": 1, "field": "customer_id", "value": ["<customer_id>"], "comparator": "in", "group": "report"}], "criteria_string": "1"}}}` instead: that customer's **open** invoices only, oldest first, at `invoiceaging.group_list[0].group_list[].group_list[]` (`id` = invoice_id, `transaction_number`, `due_date`, `balance`, `currency_code`, `age`, `status`); page while `has_more_page`. The report ignores `from_date`/`to_date` (it lists every open invoice as of today; tested live 2026-12) and sorts oldest first, so for "the latest invoice" read `page_context.total_pages` from page 1 and go straight to the last page. The report's amounts are in the organization's base currency (its totals are labelled that way), even when a row's `currency_code` is the customer's: label them in the base currency, and never compare them with `Get_a_Customer` balances, which are in the customer's currency (tested live 2026-12). Say once that paid invoices are not shown. An `INV-…` lookup refused this way: ask for the customer's name instead.
   When the user asks about one subscription's invoices ("invoices for SUB-00012") and the customer has more than one subscription, call instead with `"subscription_id": "<subscription_id>"` in place of `customer_id` and `"per_page": 6` (its latest 6).
4. `List_all_Payments` (`payments[]`: `date`, `amount`, `invoice_number`, `status`): `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "PaymentStatus.All"}}`

Then, for the subscription asked about (or the only one; if several and none named, show one line each and ask), `Get_a_Subscription` (`status`, `plan`, `current_term_ends_at` = next renewal, `auto_collect`, `scheduled_cancellation_date`, `activated_at` = start): `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<subscription_id>"}}`

## 3. Disputes ("they say they paid")

Match each payment to its invoice by `invoice_number`. For the invoice in question, `Get_an_Invoice` (above) shows `payments[]` and `credits[]`; only if `credits[]` is not empty, `Get_a_Credit_Note` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"creditnote_id": "<id>"}}`. Look for: payment recorded against another invoice, partial payment, duplicate charges, unused credits (`unused_credits_receivable_amount` > 0) not applied, payment not recorded at all.

## 4. Payment failure

Run when the user asks why a payment failed, gives an error code, or the subscription is past due / unpaid or a payment shows as failed. Read [references/payment-failure.md](references/payment-failure.md) only then; it has the three calls and the cause → fix table.

## Output

```
<Customer> · <email> · Outstanding $X · Unused credits $X
SUBSCRIPTION  SUB-XXXXX · <Plan> · $XX/<interval> · ACTIVE|TRIAL|PAST_DUE|NON_RENEWING|CANCELLED
  Started <date> (tenure X months) · Next renewal <date> · Auto-collect Yes/No
TIMELINE (oldest first, invoices, payments and credits together)
[May 1]   📄 INV-10045 created       USD 2,500  due Jun 1
[May 15]  💳 Payment received        USD 1,000  partial
[Jun 2]   ⚠  INV-10045 overdue       USD 1,500  remaining
[Jun 10]  ❌ Payment failed                  card declined
FINDINGS
• Did they pay? yes/no/partial — amount, date, invoice
• Open balance: amount and which invoices
• Anomalies: duplicates, missing payments, credits not applied
HEALTH: 🟢 No issues | ⚠ past due · cancels on <date> · partial payment · last paid X days ago
```

Show the latest 12 timeline entries by default (all when investigating a dispute) and say how many were left out. Add the failure block from step 4 when it ran.

## Rules

- NON_RENEWING: show the scheduled cancellation date prominently. Cancelled: cancellation date and reason if present.
- No invoices: "No invoice history for this customer." Payments that don't map to invoices: "⚠ Payment-to-invoice mapping unclear — manual reconciliation may be needed."
- Read-only: never retries payments, applies credits, or changes invoices, subscriptions or cards. To chase the open balance, suggest **chase-overdue-invoices**. Suggest turning auto-collect on only when the `Get_a_Subscription` reply shows a saved card; none shown or unclear → say a card must be added first (auto-collect charges a saved card).
