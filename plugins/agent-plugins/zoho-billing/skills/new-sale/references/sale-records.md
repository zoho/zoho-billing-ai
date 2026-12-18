# Sale records: JSON

Used by new-sale. `<org>` is the organization ID; every call carries `"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}`, written in full below. Reads were tested live 2026-12 (the invoice list by customer is the check-customer-account call; the local test build refused it with "Plain Query Usage Not allowed", a test-server limit); write schemas were checked 2026-12 and none was run in testing.

## Reads

| Tool | `arguments` |
|---|---|
| `ZohoBilling_Search_Customers` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<name or email>", "page": 1, "per_page": 25}}` |
| `ZohoBilling_Get_a_Customer` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"customer_id": "<customer_id>"}}` |
| `ZohoBilling_List_all_Plans` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "PlanStatus.ACTIVE", "page": 1, "per_page": 50}}` |
| `ZohoBilling_List_all_Addons` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "AddonStatus.ACTIVE", "page": 1, "per_page": 200}}` |
| `ZohoBilling_List_all_Items` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "Status.Active", "page": 1, "per_page": 200}}` |
| `ZohoBilling_Get_a_Quote` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"estimate_id": "<estimate_id>"}}` |
| `ZohoBilling_List_all_Invoices` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "Status.All", "sort_column": "invoice_date", "page": 1, "per_page": 50}}` |
| `ZohoBilling_List_all_Payments` | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "PaymentStatus.All"}}` |

Keep from plans: `plan_id` (the item ID on quote and invoice lines; tested 2026-12: a quote line's `item_id` equals the plan's `plan_id`), `plan_code`, `name`, `recurring_price`, `interval_unit`. From add-ons: `addon_id`, `addon_code`, `price_brackets`. From items: `item_id`, `name`, `rate`. Invoices: `invoice_id`, `invoice_number`, `status`, `balance`. Payments: `payment_id`, `payment_number`, `amount`, `date`, `payment_mode`.

## Writes

**Customer**
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"display_name": "<name>", "email": "<email>"}}
```
Add `"currency_code"` only when it differs from the organization's.

**Quote** (`estimate_type` `new_subscription` for a plan; leave it out for a one-time quote):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"customer_id": "<customer_id>", "estimate_type": "new_subscription", "date": "<today>", "expiry_date": "<today + 30>", "line_items": [{"item_id": "<plan_id or item_id>", "quantity": 1, "rate": <price>}]}}
```
A discount the user stated goes on the line as `"discount": "<n>%"`.

**Mark quote accepted** (only when the customer said yes outside Zoho Billing):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"estimate_id": "<estimate_id>"}}
```

**Subscription**
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"customer_id": "<customer_id>", "plan": {"plan_code": "<plan_code>", "quantity": 1}, "addons": [{"addon_code": "<addon_code>", "quantity": 1}], "starts_at": "<YYYY-MM-DD>", "auto_collect": false}}
```
From an accepted quote: `"body": {"customer_id": "<customer_id>", "subscription_estimate_id": "<estimate_id>"}`; plan, prices and coupon come from the quote. Leave out `addons` when none. The schema lists `account_id`, `card_id` and `customer` as required; Zoho Billing usually accepts an existing `customer_id` without them. If it names a missing field, ask the user; never guess an ID.

**Invoice**
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"customer_id": "<customer_id>", "date": "<today>", "invoice_items": [{"product_id": "<item_id>", "quantity": 1, "price": <price>}]}}
```

**Payment link**
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"customer_id": "<customer_id>", "payment_amount": "<amount>", "description": "<what for>", "expiry_time": "<YYYY-MM-DD>"}}
```

**Payment** (money already received; `payment_mode`: `check`, `cash`, `creditcard`, `banktransfer`, `bankremittance`, `others`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"customer_id": "<customer_id>", "amount": <amount>, "payment_mode": "<mode>", "date": "<YYYY-MM-DD>", "invoices": [{"invoice_id": "<invoice_id>", "amount_applied": <amount>}]}}
```
The applied amounts add up to at most `amount`; never more than an invoice's `balance`.

**Credit note**
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "body": {"customer_id": "<customer_id>", "date": "<today>", "creditnote_number": "<number>", "creditnote_items": [{"code": "<plan, add-on or item code>", "quantity": 1, "price": <amount>}]}}
```
`creditnote_number` is required by the schema: leave it out first when the organization numbers credit notes automatically; if Zoho asks for it, ask the user. To use it on an invoice, **unused-credits**.

**Refund a payment**
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"payment_id": "<payment_id>"}, "body": {"amount": <amount>, "description": "<reason>"}}
```
At most the payment's `amount`. Zoho Billing creates a credit note and refunds it.

**Email an invoice** / **Email a quote** (after their own yes):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"invoice_id": "<invoice_id>"}, "body": {"to_mail_ids": ["<email>"], "subject": "<subject>", "body": "<body as simple HTML>"}}
```
For a quote, `"estimate_id"` in place of `"invoice_id"`.

**If Zoho refuses** a `List_all_Invoices` call filtered by `customer_id`, `search_text` or `invoice_number_contains` with code 1000 "Plain Query Usage Not allowed" (some Zoho builds; tested live 2026-12), use `ZohoBilling_Get_AR_Aging_Details_Report` with `{"query_params": {"organization_id": "<org>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "group_by": "none", "entity_list": "invoice", "is_new_flow": false, "filter_by": "InvoiceDate.CustomDate", "from_date": "<today minus 10 years plus 1 day>", "to_date": "<today>", "page": 1, "per_page": 25, "rule": {"columns": [{"index": 1, "field": "customer_id", "value": ["<customer_id>"], "comparator": "in", "group": "report"}], "criteria_string": "1"}}}` instead: that customer's **open** invoices only, oldest first, at `invoiceaging.group_list[0].group_list[].group_list[]` (`id` = invoice_id, `transaction_number`, `due_date`, `balance`, `currency_code`, `age`, `status`); page while `has_more_page`. Say once that paid invoices are not shown.
