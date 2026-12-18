---
name: invoice-investigator
description: >-
  One customer's invoices, payments and credit notes as a timeline to settle disputes:
  did they pay, what is open, duplicates, unapplied credits. Use for "customer says they
  paid", "check invoice INV-…", "invoice dispute". Not for overdue lists (use
  collections-agent) or one subscription (use subscription-lookup).
argument-hint: "[customer name or invoice number]"
---

# Invoice Investigator

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_List_all_Invoices` | Read | Step 1–2 |
| `ZohoBilling_Search_Customers` | Read | Step 1 |
| `ZohoBilling_Get_an_Invoice` | Read | Step 1 |
| `ZohoBilling_Get_a_Customer` | Read | Step 2 |
| `ZohoBilling_List_all_Payments` | Read | Step 2 |
| `ZohoBilling_Get_a_Credit_Note` | Read | Step 2 (optional) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Step 1 — Resolve the subject

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

- Empty `$ARGUMENTS`: ask "Which customer or invoice number should I investigate?"
- Invoice number (`INV…`): `List_all_Invoices` with `search_text`, then `Get_an_Invoice` with its `invoice_id`; take `customer_id` from it.
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<INV-number>", "page": 1, "per_page": 25}}
```
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"invoice_id": "<invoice_id>"}}
```
- Customer name: `Search_Customers` (`results[]`: `id`, `text`) with the same `query_params` as the invoice search (`search_text` = name); confirm if several match.

## Step 2 — Fetch (in parallel)

1. `Get_a_Customer` (`outstanding_receivable_amount`, `unused_credits_receivable_amount`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"customer_id": "<customer_id>"}}
```
2. `List_all_Invoices` for the customer (paginate while `page_context.has_more_page`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "Status.All", "sort_column": "invoice_date", "page": 1, "per_page": 200}}
```
3. `List_all_Payments` (`payments[]`: `date`, `amount`, `invoice_number`, `status`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "PaymentStatus.All"}}
```
4. Only if an invoice lists `credits[]`: `Get_a_Credit_Note` with `"path_variables": {"creditnote_id": "<id>"}` and the same headers.

## Output

One chronological timeline (not separate lists), every invoice and payment for the customer:
```
Invoice Investigation — [Customer]
[May 1]   📄 INV-10045 created       $2,500  due Jun 1
[May 15]  💳 Payment received        $1,000  partial
[Jun 2]   ⚠  INV-10045 overdue       $1,500  remaining
[Jun 10]  ❌ Payment failed                  card declined
Open balance: $4,000
FINDINGS
• Did they pay? yes/no/partial — amount, date
• Open balance? amount and which invoices
• Anomalies: duplicate charges, missing payments, credits not applied
```

## Constraints

- No invoices: "No invoice history for this customer". Invoice not found: "Invoice [ID] not found — check the number and try again".
- Payments that don't map to invoices: "⚠ Payment-to-invoice mapping unclear — manual reconciliation may be needed".
- Propose-only: no invoice or payment changes.
