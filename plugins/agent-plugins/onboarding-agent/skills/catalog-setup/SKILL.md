---
name: catalog-setup
description: >-
  Internal step of onboarding-agent: creates an approved setup plan (products, plans,
  add-ons, items) in order, one call at a time. Never edits existing records.
user-invocable: false
---

# Catalog setup

**Important**: every call here is a **write**. Run only with a setup plan the owner approved in this conversation (from `onboarding-orchestrator` or shown and approved here). A plain "yes" to another question is not approval.

Input: `organization_id`, `mode`, currency, and the approved plan (products, plans with code/price/interval/setup fee/trial, add-ons with type/price/plans, items). Records marked *(already exists)* are skipped.

## Tools

| Tool | Read or write | Order |
|---|---|---|
| `ZohoBilling_Create_a_Product` | **Write** | 1 |
| `ZohoBilling_Create_a_Plan` | **Write** | 2 (needs `product_id`) |
| `ZohoBilling_Create_an_Addon` | **Write** | 3 (needs plan codes) |
| `ZohoBilling_Create_an_Item` | **Write** | 4 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

Before the first create, check the create arguments once: with the connector, fetch the schemas of the create tools you will use in one `ZohoMCP_getSchema` call; on a custom server the tool definitions already carry them. Writes are worth this check; reads are not.

## Create in order

After `create all` (or approval of a changed plan), create the records **one call at a time, in this order**, because plans need a product ID and add-ons need plan codes; items come last and need nothing else. Before starting, say: "Creating <E> records: <P> products, <N> plans, <A> add-ons, <I> items."

**Product** (`ZohoBilling_Create_a_Product`), skipping any product that already exists:

```json
{
  "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" },
  "body": { "name": "<product name>", "description": "<one line from the owner or website>" }
}
```

**Plan** (`ZohoBilling_Create_a_Plan`), using the `product_id` from the product reply:

```json
{
  "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" },
  "body": {
    "product_id": "<product_id>",
    "name": "<plan name>",
    "plan_code": "<plan code>",
    "recurring_price": <price>,
    "interval": <1, 3 or 6>,
    "interval_unit": "<months or years>",
    "setup_fee": <joining fee, only if there is one>,
    "trial_period": <days, only if there is a trial>
  }
}
```

**Add-on** (`ZohoBilling_Create_an_Addon`). For a one-time add-on use `"type": "one_time"`; for a recurring one use `"type": "recurring"` and add `"interval_unit": "monthly"` or `"yearly"`:

```json
{
  "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" },
  "body": {
    "product_id": "<product_id>",
    "name": "<package name>",
    "addon_code": "<package code>",
    "type": "<one_time or recurring>",
    "unit_name": "<short unit, max 20 chars, e.g. package>",
    "pricing_scheme": "unit",
    "price_brackets": [ { "price": <price> } ],
    "applicable_to_all_plans": false,
    "plans": [ { "plan_code": "<plan code>" } ]
  }
}
```

**Item** (`ZohoBilling_Create_an_Item`), for one-time sales, skipping any item that already exists with the same name:

```json
{
  "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" },
  "body": { "name": "<item name>", "rate": <price>, "product_type": "<service or goods>", "description": "<one line, optional>" }
}
```

After each call, check the reply: `code` is `0` and the returned name and price match what was approved. Show one progress line per record: `✓ Plan Gym Monthly · gym-monthly`.

If a call fails, or the reply does not match: stop. Show what was created, what failed and the error in plain words, and offer to continue with the rest. Do not retry, and do not try a different tool to work around it.

When done, report to the caller: created records (name, code, id), skipped ones and any failure.

## Known limits

- Taxes cannot be created through the connector, so plans are created without tax; the checklist covers adding it.
- Items and add-ons in this skill use a single price (`pricing_scheme` `unit`). Tiered or volume pricing is set up in Zoho Billing.
- Plans renew automatically by default. Fixed-length plans (`billing_cycles`) are not offered here; mention them if the owner asks.
