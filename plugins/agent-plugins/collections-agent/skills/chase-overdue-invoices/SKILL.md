---
name: chase-overdue-invoices
description: >-
  Get paid on overdue invoices in Zoho Billing: total owed and overdue by age, the
  overdue invoice list, who to chase first, reminder drafts emailed after approval, and
  automatic reminders. Use for "who owes me money", "which invoices are overdue", "who
  should I chase today", "send payment reminders". Not for DSO (collection-health),
  write-off risk (/billing-skills:bad-debt-risk) or failed card payments
  (/billing-skills:revenue-at-risk).
argument-hint: "[organization] [customer name | invoices | automatic]"
---

# Chase Overdue Invoices

**Important**: Steps 1 to 4 only read. Step 5 sends emails, and only after an explicit yes. Automatic reminders are created only after their own approval. Never charge cards, record payments or change invoices.

Arguments: `organization` (ID or name; default org), then optionally a `customer name` (skip to Step 4 for them), `invoices` (Step 2b only) or `automatic` (Step 6).

General questions (reminder wording, when to call): answer from [reminder-emails.md](references/reminder-emails.md) without calling Zoho Billing, then offer to check the user's numbers. Read that file only for such questions.

Open with: "Here's who owes you money and who to follow up first. Nothing is sent until you approve it." Close by offering what is not done yet: **'remind 1 to 5'** or **'remind customers automatically before the due date'**.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_AR_Aging_Summary_Report` | Read | 2 |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | 2b, only for an invoice list |
| `ZohoBilling_Get_Time_to_Pay_Report` | Read | 2 |
| `ZohoBilling_List_all_Invoices` | Read | 4 |
| `ZohoBilling_List_all_Contact_Persons` | Read | 4, only when an invoice has no email |
| `ZohoBilling_Email_an_Invoice` | **Write: sends email** | 5, after approval |

Automatic reminders use four more tools, listed in [automatic-reminders.md](references/automatic-reminders.md); load them only if asked.

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

**Shortcuts:** "total overdue" → Steps 1-2, summary lines only. "Which invoices are overdue" → Steps 1, 2b. Named customers → Steps 1, 4. Autopilot or "did reminders go out" → Steps 1, 6.

## Workflow

### 1. Organization

Given an ID: `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments), the named org, else `is_default_org: true`. On failure, report it in one line and stop. Keep `organization_id`, `name`, `mode`, `currency_code`; state name and mode in one line.

### 2. Who owes what (two calls, in parallel)

`ZohoBilling_Get_AR_Aging_Summary_Report`, one call for every customer, largest balance first:

```json
{"query_params": {"organization_id": "<organization_id>", "report_by": "customer", "show_by": "overdueamount", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDueDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "sort_column": "total", "sort_order": "D", "page": 1, "per_page": 25, "response_option": 1}}
```
Keep exactly: `is_new_flow: false` (else ages count from the invoice date), range ≤ 10 years, `per_page` ≥ 25. Read `page_context.sum_columns` (`total`, `current` = not yet due, `intervals`; overdue = `total` − `current`), `page_context.total` (customers), and from inner `group_list` rows `name`, `id`, `total`, `overdue`, `sent` (not yet due), `intervals`. Amounts are in the org currency. No rows → "Nobody owes <organization> money right now." and stop.

`ZohoBilling_Get_Time_to_Pay_Report`, payment habit per customer:

```json
{"query_params": {"organization_id": "<organization_id>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
Rows in `time_to_pay[].timetopay[]`: `customer_id`, `range_0-15`, `range_16-30`, `range_31-45`, `range_above45` (% of paid invoices paid within those days). **Pays on time** = `range_0-15` + `range_16-30`. Not listed = no payment history.

### 2b. Overdue invoice list (only when asked)

Follow [overdue-invoice-list.md](references/overdue-invoice-list.md) (`ZohoBilling_Get_AR_Aging_Details_Report`).

### 3. Who to chase today

> **<organization>: <currency> <total> owed by <count> customers** · <overdue> overdue · <current> not yet due
> Overdue by age: 1-30 <a> · 31-60 <b> · 61-90 <c> · 90+ <d>

**Chase score** = `overdue` × likelihood; likelihood = Pays on time ÷ 100 (no history: 0.5), −0.2 if the largest bucket is 61-90, −0.4 if 90+, clamped to 0.1–0.9. Rank the top 10 (by `total` if the user asked "who owes the most") as `# | Customer | Overdue | Pays on time | Next step`.

**Next step** from the bucket holding most of the customer's overdue money (tie → older): 1-30 Friendly reminder · 31-60 Firm reminder · 61-90 Call this week · 90+ Call today; overdue under 5% of balance → Not due yet. 90+ holding a quarter or more → Call today. Pays on time under 50% → one step firmer. Below the table, name customers whose balance is mostly not yet due, so they are not chased early.

Then ask: **Who should I remind?** `remind 1, 3, 5` · `remind all` · `show 2` (their overdue invoices) · `automatic` · `none`

### 4. Draft the reminders

Per chosen customer (one call each, `id` from Step 2; a name not in Step 2 → `"search_text": "<name>"` instead of `customer_id`), `ZohoBilling_List_all_Invoices`:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "query_params": {"customer_id": "<id>", "filter_by": "Status.OverDue", "sort_column": "due_date", "sort_order": "A", "per_page": 25}}
```
Keep only `invoice_id`, `invoice_number`, `customer_name`, `email`, `due_date`, `balance`, `currency_code`, `payment_expected_date`, `is_viewed_by_client` (do not raise `per_page`).

- `payment_expected_date` today or later → promised to pay: hold that invoice back and say so.
- Email: the invoice's `email`; if empty, `ZohoBilling_List_all_Contact_Persons` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "path_variables": {"customer_id": "<id>"}, "query_params": {"per_page": 10}}`, first contact with an email; none → list under **No email: call instead**.

Draft one reminder per invoice per [reminder-emails.md](references/reminder-emails.md), in its compact format.

### 5. Send only what is approved

> **Nothing has been sent yet.** `send all` (<E> emails to <N> customers) · `send 1, 3` · `edit 2` / `show 2` · `none`

If `mode` is `live`, first say: "<organization> is a live organization: these go to real customers." Understand plain replies. Before sending, list each email (`1. Acme Ltd → billing@acme.com · INV-0012`), then "<E> emails to <N> customers", and ask for a final yes.

On yes, one `ZohoBilling_Email_an_Invoice` call per invoice:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "path_variables": {"invoice_id": "<invoice_id>"}, "body": {"to_mail_ids": ["<recipient email>"], "subject": "<approved subject>", "body": "<approved body>"}}
```

- One send per turn, reading its reply first. On a failure stop, report sent and failed; retry only if asked.
- Summary `# | Customer | Invoice | Result`, then: "'Sent' means the email left Zoho Billing; bounces go to your organization's sender address."

### 6. Automatic reminders (only if asked)

Follow [automatic-reminders.md](references/automatic-reminders.md). Do not offer it for other organizations.

## Rules

- **Only live Zoho Billing data** from this conversation, never files or memory; if a call fails or is not approved, say so and stop that part.
- Tables ≤ 5 short columns; emails and drafts as numbered lines.
- Reuse Step 2 for follow-ups ("customers 11 to 25" → next page only); look up the org once.
- Never send to an address the user has not seen in the confirmation list.
- Never add amounts in different currencies; invoice rows keep their own `currency_code`.
