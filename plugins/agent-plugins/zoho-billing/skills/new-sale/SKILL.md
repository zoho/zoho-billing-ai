---
name: new-sale
description: >-
  Record a sale in Zoho Billing after approval: customer, quote, subscription (also
  from an accepted quote), invoice, payment link, recorded payment, credit note or
  refund. Use for "create a quote for Acme", "start a subscription", "invoice this
  customer", "send a payment link", "refund this payment". Not for changing a
  subscription (use manage-subscriptions).
argument-hint: "[organization] [what to create] [customer] [plan, items, amounts]"
---

# New Sale

Creates the records of a sale, one at a time, each shown first and created only after an explicit yes. Quote → subscription or invoice → payment link or payment; refunds and credit notes go the other way. Prices come from the catalog; nothing is invented.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Search_Customers` | Read | 2 |
| `ZohoBilling_Get_a_Customer` | Read | 2 |
| `ZohoBilling_List_all_Plans` | Read | 3 |
| `ZohoBilling_List_all_Addons` | Read | 3 |
| `ZohoBilling_List_all_Items` | Read | 3 |
| `ZohoBilling_Get_a_Quote` | Read | 3 (from a quote) |
| `ZohoBilling_List_all_Invoices` | Read | 3 (payment, credit note) |
| `ZohoBilling_Get_AR_Aging_Details_Report` | Read | 3 (fallback for invoices) |
| `ZohoBilling_List_all_Payments` | Read | 3 (refund) |
| `ZohoBilling_Create_a_Customer` | **Write, after approval** | 5 |
| `ZohoBilling_Create_a_Quote` | **Write, after approval** | 5 |
| `ZohoBilling_Mark_a_Quote_as_Accepted` | **Write, after approval** | 5 |
| `ZohoBilling_Create_a_Subscription` | **Write, after approval** (may charge a card) | 5 |
| `ZohoBilling_Create_an_Invoice` | **Write, after approval** | 5 |
| `ZohoBilling_Create_a_Payment_Link` | **Write, after approval** | 5 |
| `ZohoBilling_Create_a_Payment` | **Write, after approval** (records money received) | 5 |
| `ZohoBilling_Create_a_Credit_Note` | **Write, after approval** | 5 |
| `ZohoBilling_Refund_a_Payment` | **Write, after approval** (returns money) | 5 |
| `ZohoBilling_Email_an_Invoice` | **Write, after approval** (sends email) | 6 |
| `ZohoBilling_Email_a_Quote` | **Write, after approval** (sends email) | 6 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

Every call after Step 1 includes `"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}`. The JSON for each read and write is in [sale-records.md](references/sale-records.md); read it at Step 2.

**Steps 1–4 only read. Step 5 creates one record per yes; Step 6 emails only after its own yes.** Never deletes, voids or changes an existing record, never charges a card outside a subscription the user approved, and never sends an email in the same yes as a create.

**Open**: "Let's set up the sale. Nothing is created until you approve it." **Close** with what was created (number and link) and what is not done (e.g. "The invoice was not emailed. Say **'email it'** to send it.").

## Workflow

### 1. Organization

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `mode` (test/live), `currency_code`; say which organization and mode in one line.

### 2. What and for whom

Record asked for: **quote** (new subscription, or a one-time invoice quote), **subscription** (new, or from an accepted quote), **invoice**, **payment link**, **payment** (money already received offline), **credit note**, **refund**. Unclear ("set up Acme on Pro") → a subscription; "send them a price" → a quote. Ask only when two readings differ in effect (quote vs subscription).

Customer: search by name or email. One match → use it. Several → numbered list, ask. None → offer to create one (display name and email are needed; ask for them once). Keep `customer_id`, `display_name`, `email`, `currency_code`.

### 3. Gather the details

| Record | Needs | Read first |
|---|---|---|
| Quote | plan or items, quantity, price, expiry | plans, add-ons or items |
| Subscription | plan, quantity, add-ons, start date, auto-collect | plans, add-ons; the quote when "from quote" |
| Invoice | items, quantity, price, date | items |
| Payment link | amount, what for, expiry | — |
| Payment | amount, mode, date, which invoices | the customer's unpaid invoices |
| Credit note | items or amount, reason, invoice to apply to | the customer's invoices |
| Refund | which payment, amount | the customer's payments |

Prices: the catalog price unless the user states another; a stated price lower than the catalog price → show both. Plan names come only from the plan list (match name or code, any case; several → ask). The plan for a new customer is unclear → suggest **recommend-plan** first. Missing details: ask once, all together; defaults: quantity 1, starts today, quote expires in 30 days, auto-collect off unless the customer has a card.

Subscription with auto-collect on, the customer has no card → create with auto-collect off and offer a payment link after.

### 4. Show it

> **About to create a <record> for <customer>** (<organization>, <mode>)
> Lines: numbered, `<name> ×<qty> @ <price> = <amount>`
> Total before tax: <amount> <currency> (Zoho Billing adds tax)
> <record-specific line: starts <date> · auto-collect <on/off> · charges the card now: <yes/no> | applies <amount> to INV-… | refunds <amount> to <payment mode>>

Then: "**Create this <record>?** `yes` · `change it` · `no`". If `mode` is `live`: "<organization> is live: this creates a real <record> for a real customer." Refund or payment: add "Money records cannot be undone from here."

### 5. Create (after yes)

One create per yes. Read its reply; show the number (`estimate_number`, `subscription_number`, `invoice_number`, `creditnote_number`, `payment_number`) and the link when the reply has one (`estimate_url`, `invoice_url`, `url` of the payment link). Failure → show Zoho's message in one line; never retry without a new yes. A record that depends on the one before (subscription from a quote, payment on an invoice) is offered as the next step, not created on the same yes.

### 6. What next

Offer, as one line each, only what fits: email the quote or invoice (`ZohoBilling_Email_a_Quote` / `ZohoBilling_Email_an_Invoice`, recipient = the customer's email shown first, its own yes); a payment link for an unpaid invoice; mark an accepted quote and create its subscription; **manage-subscriptions** for later changes.

## Rules

- Only Zoho Billing data from this conversation; never invent a customer, plan, item, price, tax, number or email address.
- One customer per run. "Invoice all customers on Basic" → stop: "Bulk sales are not done here."
- Never send to an address the user has not seen.
- Amounts in the customer's currency; never mix currencies on one record.

## Known limits

Write calls were checked against the connector's schemas only (2026-12); none was run in testing. Zoho Billing has no tool to convert a quote to an invoice here; quotes become subscriptions with `subscription_estimate_id`, and one-time quotes are converted in Zoho Billing.
