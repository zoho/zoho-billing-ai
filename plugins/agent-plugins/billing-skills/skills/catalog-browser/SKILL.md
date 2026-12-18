---
name: catalog-browser
description: >-
  Products, plans (price, interval, trial), add-ons and items, optionally for one
  product. Use for "what plans do we have", "show the catalog", "pricing". Not for one
  subscription's plan (use subscription-lookup) or setting up a catalog (use
  onboarding-agent).
argument-hint: "[product name to filter — optional]"
---

# Catalog Browser

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_List_all_Products` | Read | Fetch 1 |
| `ZohoBilling_List_all_Plans` | Read | Fetch 2 |
| `ZohoBilling_List_all_Addons` | Read | Fetch 3 |
| `ZohoBilling_List_all_Items` | Read | Fetch 4 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

## Fetch (in parallel)

All four use this shape; add the `query_params` shown in the table:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"page": 1, "per_page": 200}}
```

| # | Tool | Add to `query_params` |
|---|------|--------|
| 1 | `ZohoBilling_List_all_Products` | — |
| 2 | `ZohoBilling_List_all_Plans` | `"filter_by": "PlanStatus.All"` (split by `status`) |
| 3 | `ZohoBilling_List_all_Addons` | `"filter_by": "AddonStatus.ACTIVE"` |
| 4 | `ZohoBilling_List_all_Items` | — |

Paginate while `page_context.has_more_page` is true. Plans carry `product_id`, `recurring_price`, `interval`, `interval_unit`, `trial_period`; add-ons carry `type` (recurring / one_time) and `price_brackets`.

## Output

```
PRODUCTS & PLANS
Product: Zoho Billing Pro
  ├── Starter       $29/month   14-day trial
  └── Enterprise    $199/month
ADD-ONS (N)
  • Extra Storage    $5/GB/month
ONE-TIME ITEMS (N)
  • Setup Fee        $299
Total: N products · N active plans · N add-ons · N items
Inactive plans (N)
```

## Constraints

- Active plans grouped under their `product_id`; inactive plans only counted at the bottom.
- With `$ARGUMENTS`, show only matching products/plans; no match: "No products or plans matching '[filter]' — showing full catalog". No products: "No products found — set up the catalog in Zoho Billing first."
- Propose-only: no catalog changes.
