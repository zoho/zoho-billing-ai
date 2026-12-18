---
name: recovery-cohort-builder
description: "Internal step of recovery-agent: fetches the last 7 days of lost opportunities (failed signups) and abandoned carts and writes one normalized cohort sorted by lost value for recovery-strategy. The only recovery step that calls Zoho Billing."
user-invocable: false
---

# Recovery Cohort Builder

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Lost_Opportunities_Report` | Read | 2 |
| `ZohoBilling_Get_Abandoned_Carts_Report` | Read | 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Workflow

**1. Organization** — unless the user or orchestrator gave an `organization_id`, call `ZohoBilling_List_all_Organizations` (no arguments); use the org the user named, else `is_default_org: true`. State its `name` and `mode` (test/live) in one line. Keep `currency_code` for rows without a currency.

**2. Fetch both reports in parallel** with `from_date` = today − 7, `to_date` = today (`YYYY-MM-DD`):

```json
{"query_params": {"organization_id": "<organization_id>", "from_date": "<from_date>", "to_date": "<to_date>", "page": 1, "per_page": 200}}
```

- Lost opportunities: rows in `data.payments`. The report returns the whole range in one call; do not paginate.
- Abandoned carts: paginate while `page_context.has_more_page` is `true`. On error code `107425` ("Abandoned cart tracking is disabled"), record 0 carts, note "Abandoned cart tracking is off (Settings → Hosted Payment Pages)" and continue.

**3. Normalize** each row to:

```json
{"source": "lost_opportunity|abandoned_cart", "record_id": "", "customer_name": null, "email": null, "plan_name": null, "lost_value": 0, "currency": "", "days_since_event": 0, "event_date": "YYYY-MM-DD", "stage": null, "raw": {}}
```

Row field names are not confirmed live (no test rows); take the first candidate present, else `null`:

| Field | Lost opportunity | Abandoned cart |
|---|---|---|
| `record_id` | `opportunity_id`, `id` | `cart_id`, `id` |
| `customer_name` | `customer_name`, `contact_name` | `customer_name`, `visitor_name` |
| `email` | `email`, `contact_email` | `email`, `customer_email` |
| `plan_name` | `plan_name`, `product_name` | `plan_name`, `product` |
| `lost_value` | `amount`, `total`, `plan_price` | `cart_total`, `amount`, `plan_price` |
| `event_date` | `lost_date`, `closed_date`, `date` | `abandoned_date`, `created_time` |
| `stage` | `stage`, `lost_stage` | `checkout_step` |

`days_since_event` = today − `event_date`. Non-numeric `lost_value` → `0`; unparseable date → `event_date` and `days_since_event` `null`. Same `record_id` in both sources → keep both with `duplicate_flag: true`.

**4. Sort and write** — lost opportunities first, then abandoned carts, each by `lost_value` descending. Write `<workspace>/recovery-runs/<DATE>/cohort-raw.json` (a JSON list). Return to the orchestrator: org name/mode, count and total lost value per source, any notes.
