---
name: chase-overdue-invoices
description: >-
  Get paid on overdue invoices in Zoho Billing: who to chase first, reminder emails
  after approval, automatic reminders and invoices at risk of write-off. Use for "who
  owes me money", "send payment reminders", "remind customers automatically", "bad
  debt risk". Not for DSO (use collection-performance), failed card payments (use
  failed-payments), "they paid" (use check-customer-account) or automations (use
  automate-tasks).
argument-hint: "[organization] [customer name | invoices | automatic | write-off]"
---

# Chase Overdue Invoices

From "who owes me?" to the sent reminder in one conversation, for every customer (one report call covers tens of thousands). Works the same for invoice-only and subscription businesses.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_AR_Aging_Summary_Report` | Read | 2 |
| `ZohoBilling_Get_Time_to_Pay_Report` | Read | 2 |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | 2b, 7 |
| `ZohoBilling_List_all_Invoices` | Read | 4 |
| `ZohoBilling_List_all_Contact_Persons` | Read | 4, only when an invoice has no email |
| `ZohoBilling_Email_an_Invoice` | **Write, after approval** (sends email) | 5 |
| `ZohoBilling_List_all_Email_Alerts`, `ZohoBilling_List_all_Email_Alert_Execution_History` | Read | 6 |
| `ZohoBilling_Create_an_Email_Alert` | **Write, after approval** | 6 |
| `ZohoBilling_Mark_an_Email_Alert_as_Inactive` | **Write**, only to undo an alert Zoho saved wrongly | 6 |
| `ZohoBilling_Get_Payment_Failures_Report`, `ZohoBilling_Get_Bad_Debt_Report` | Read | 7 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

**Important**: Steps 1 to 4 and 7 only read. Step 5 sends emails, and only after an explicit yes. Automatic reminders are created only after their own approval. Never charge cards, record payments, write off or change invoices.

Arguments: `organization` (ID or name; default org), then optionally a `customer name` (skip to Step 4 for them), `invoices` (Step 2b), `automatic` (Step 6) or `write-off` (Step 7).

General questions (reminder wording, tone, timing, payment terms, when to call): answer from [reminder-emails.md](references/reminder-emails.md) without calling Zoho Billing, then offer to check the user's numbers. Read that file only for such questions and for Step 4.

Open with: "Here's who owes you money and who to follow up first. Nothing is sent until you approve it." Close by offering what is not done yet: **'remind 1 to 5'**, **'set up automatic reminders'** or **'which invoices may never be paid?'**. Users don't know automatic reminders exist unless told: recommend them in Step 3 and again after Step 5, not only as a menu word.

**Shortcuts:** "total overdue" → Steps 1-2, summary lines only. "Which invoices are overdue" → Steps 1, 2b. Named customers → Steps 1, 4. Autopilot or "did reminders go out" → Steps 1, 6. Bad debt / write-off → Steps 1, 7.

## Workflow

### 1. Organization

Given an ID: `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments), the named org, else `is_default_org: true`. On failure (e.g. "account is disabled"), report it in one line and stop. Keep `organization_id`, `name`, `mode` (test/live), `currency_code`; state name and mode in one line.

### 2. Who owes what (two calls, in parallel)

`ZohoBilling_Get_AR_Aging_Summary_Report`, one call for every customer, largest balance first:

```json
{"query_params": {"organization_id": "<organization_id>", "report_by": "customer", "show_by": "overdueamount", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "sort_column": "total", "sort_order": "D", "page": 1, "per_page": 25, "response_option": 1}}
```
Keep exactly: `is_new_flow: false` (else ages count from the invoice date), range ≤ 10 years, `per_page` ≥ 25. Read `page_context.sum_columns` (`total`, `current` = not yet due, `intervals`; overdue = `total` − `current`), `page_context.total` (customers), and from inner `group_list` rows `name`, `id`, `total`, `overdue`, `sent` (not yet due), `intervals`. Amounts are in the org currency. No rows → "Nobody owes <organization> money right now." and stop.

`ZohoBilling_Get_Time_to_Pay_Report`, payment habit per customer:

```json
{"query_params": {"organization_id": "<organization_id>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
Rows in `time_to_pay[].timetopay[]`: `customer_id`, `range_0-15`, `range_16-30`, `range_31-45`, `range_above45` (% of paid invoices paid within those days). **Pays on time** = `range_0-15` + `range_16-30`. Not listed = no payment history. It counts only invoices that were paid, so a customer with large old unpaid invoices can still score 100%: never call such a customer a good payer or explain why they stopped paying; say "pays the invoices they do pay on time, but <amount> is over 90 days unpaid" and suggest a call to find out why.

### 2b. Overdue invoice list (only when asked)

Follow [overdue-invoice-list.md](references/overdue-invoice-list.md).

### 3. Who to chase today

> **<organization>: <currency> <total> owed by <count> customers** · <overdue> overdue · <current> not yet due
> Overdue by age: 1-30 <a> · 31-60 <b> · 61-90 <c> · 90+ <d>

**Chase score** = `overdue` × likelihood; likelihood = Pays on time ÷ 100 (no history: 0.5), −0.2 if the largest bucket is 61-90, −0.4 if 90+, clamped to 0.1–0.9. Rank the top 10 (by `total` if the user asked "who owes the most") as `# | Customer | Overdue | Pays on time | Next step`.

**Next step** from the bucket holding most of the customer's overdue money (tie → older): 1-30 Friendly reminder · 31-60 Firm reminder · 61-90 Call this week · 90+ Call today; overdue under 5% of balance → Not due yet. 90+ holding a quarter or more → Call today. Pays on time under 50% → one step firmer. Below the table, name customers whose balance is mostly not yet due, so they are not chased early. More customers than shown → offer "customers 11 to 25" (next page of the same call).

Then one line recommending automation (skip it if reminders were set up this session): "**Stop this building up:** reminders by hand reach only who you pick. Automatic reminders email every customer before and after each due date (for example 3 days before, on the day, 7 and 15 days after), from now on. Say `automatic` to set them up; nothing starts without your approval." When most of the overdue money is 61+ days old, add: "Most of this went unreminded for months." Do not read the existing alerts here; Step 6 does.

Then ask: **Who should I remind?** `remind 1, 3, 5` · `remind all` · `show 2` (their overdue invoices) · `automatic` · `none`. If you advised calling some customers, offer emails for the others ("remind customers 7 to 10"), not for the ones to call.

Say each thing once: the connection used and the test-organization note go in one line at the end, never repeated; after a setup, one summary, not a second recap.

### 4. Draft the reminders

Per chosen customer (one call each, `id` from Step 2; a name not in Step 2 → `"search_text": "<name>"` instead of `customer_id`), `ZohoBilling_List_all_Invoices`:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "query_params": {"customer_id": "<id>", "filter_by": "Status.OverDue", "sort_column": "due_date", "sort_order": "A", "per_page": 25}}
```
Keep only `invoice_id`, `invoice_number`, `customer_name`, `email`, `due_date`, `balance`, `currency_code`, `payment_expected_date`, `is_viewed_by_client` (rows are ~2.4 KB; do not raise `per_page`).

**If Zoho refuses** a `List_all_Invoices` call filtered by `customer_id`, `search_text` or `invoice_number_contains` with code 1000 "Plain Query Usage Not allowed" (some Zoho builds; tested live 2026-12), use `ZohoBilling_Get_AR_Aging_Details_Report` with `{"query_params": {"organization_id": "<org>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "page": 1, "per_page": 25, "rule": {"columns": [{"index": 1, "field": "customer_id", "value": ["<customer_id>"], "comparator": "in", "group": "report"}], "criteria_string": "1"}}}` instead: that customer's **open** invoices only, oldest first, at `invoiceaging.group_list[0].group_list[].group_list[]` (`id` = invoice_id, `transaction_number`, `due_date`, `balance`, `currency_code`, `age`, `status`); page while `has_more_page`. Say once that paid invoices are not shown. Its rows have no `email`, `payment_expected_date` or `is_viewed_by_client`: get the email from the contact persons (below) and skip the promised-to-pay and viewed checks, saying so.

- `payment_expected_date` today or later → promised to pay: hold that invoice back from these drafts and say so. Automatic reminders in Zoho still go out for it; never say you will hold those back.
- Email: the invoice's `email`; if empty, `ZohoBilling_List_all_Contact_Persons` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "path_variables": {"customer_id": "<id>"}, "query_params": {"per_page": 10}}`, first contact with an email; none → list under **No email: call instead**.

Draft one reminder per invoice per [reminder-emails.md](references/reminder-emails.md), in its compact format.

### 5. Send only what is approved

> **Nothing has been sent yet.** `send all` (<E> emails to <N> customers) · `send 1, 3` · `edit 2` / `show 2` · `none`

If `mode` is `live`, first say: "<organization> is a live organization: these go to real customers." Understand plain replies. Before sending, list each email (`1. Acme Ltd → billing@acme.com · INV-0012`), then "<E> emails to <N> customers", and ask for a final yes.

On yes, one `ZohoBilling_Email_an_Invoice` call per invoice (Zoho sends the invoice with the email), with its own subject and body:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "path_variables": {"invoice_id": "<invoice_id>"}, "body": {"to_mail_ids": ["<recipient email>"], "subject": "<approved subject>", "body": "<approved body>"}}
```

- One send per turn, reading its reply first. On a failure stop, report sent and failed; retry only if asked.
- Zoho error 1020 "Trying to send emails to non-permitted email IDs": the organization may not email that address (test organizations allow only approved domains; tested live 2026-12). Report it, don't retry, and offer another address or the call list.
- Summary `# | Customer | Invoice | Result`, then: "'Sent' means the email left Zoho Billing; bounces go to your organization's sender address." Then offer automatic reminders once more, as in Step 3, so the next overdue invoices are reminded without this step.

### 6. Automatic reminders (when the user says `automatic` or asks to automate)

Follow [automatic-reminders.md](references/automatic-reminders.md): due-date reminders before and after every invoice, set up and checked after approval, or "did my reminders go out". Do not offer it for other organizations.

### 7. Invoices at risk of write-off (only if asked)

Follow [write-off-risk.md](references/write-off-risk.md): each invoice heading for bad debt with a risk score, save window and save action.

## Rules

- **Only live Zoho Billing data** from this conversation, never files or memory; if a call fails or is not approved, say so and stop that part.
- Tables ≤ 5 short columns; emails and drafts as numbered lines.
- Reuse Step 2 for follow-ups ("customers 11 to 25" → next page only); look up the org once.
- After collection-performance in this conversation: reuse its organization and its Step 2e AR aging reply (same arguments as Step 2), call only Time to Pay, and continue from Step 3. When the chase follows a collections review, end Step 5 with one line: emails sent (count and total) and "Ask again next month to see DSO move."
- Never send to an address the user has not seen in the confirmation list.
- Never add amounts in different currencies; invoice rows keep their own `currency_code`.
