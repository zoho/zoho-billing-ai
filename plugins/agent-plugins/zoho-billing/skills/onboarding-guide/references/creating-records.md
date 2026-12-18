# Creating the approved records (Step 5)

Every call here is a **write**. Run only with a setup plan the owner approved in this conversation (`Create all`, or approval of a changed plan). A plain "yes" to another question is not approval. Records marked *(already exists)* are skipped.

Before the first create, check the create arguments once: with the connector, fetch the schemas of the create tools you will use in one `ZohoMCP_getSchema` call; on a custom server the tool definitions already carry them. Writes are worth this check; reads are not.

Create **one call at a time, in this order**: plans need a product ID and add-ons need plan codes; items come last and need nothing else. Before starting, say: "Creating <E> records: <P> products, <N> plans, <A> add-ons, <I> items."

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

**Add-on** (`ZohoBilling_Create_an_Addon`). One-time: `"type": "one_time"`; recurring: `"type": "recurring"` plus `"interval_unit": "monthly"` or `"yearly"`:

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

## Known limits

- Taxes cannot be created through the connector, so records are created without tax; the Step 6 checklist covers adding it.
- Add-ons and items use a single price (`pricing_scheme` `unit`); tiered or volume pricing is set up in Zoho Billing.
- Plans renew automatically. Fixed-length plans (`billing_cycles`) are not offered here; mention them if the owner asks.
