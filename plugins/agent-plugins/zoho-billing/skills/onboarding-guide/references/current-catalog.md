# Show the current catalog

Used by onboarding-guide for "what plans do we have", "show the catalog", "our pricing", "list my items", optionally filtered by a product or name. Read-only. The organization is already chosen (onboarding-guide Step 1); `<org>` is its `organization_id`.

## 1. Fetch (in parallel)

All four use this shape; add the `query_params` shown in the table:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"page": 1, "per_page": 200}}
```

| # | Tool | Add to `query_params` |
|---|------|--------|
| 1 | `ZohoBilling_List_all_Products` | — |
| 2 | `ZohoBilling_List_all_Plans` | `"filter_by": "PlanStatus.All"` (split by `status`) |
| 3 | `ZohoBilling_List_all_Addons` | `"filter_by": "AddonStatus.ACTIVE"` |
| 4 | `ZohoBilling_List_all_Items` | `"filter_by": "Status.Active"` |

Paginate while `page_context.has_more_page` is true. Plans carry `product_id`, `plan_code`, `recurring_price`, `interval`, `interval_unit`, `trial_period`, `setup_fee`; add-ons carry `type` (recurring / one_time) and `price_brackets`; items carry `rate` and `product_type`.

## 2. Output

```
PRODUCTS & PLANS
Product: CloudDesk
  ├── Starter Monthly   ₹999/month   14-day trial · setup ₹500
  └── Enterprise        ₹9,999/year
ADD-ONS (N)
  • Extra Storage       ₹500/month
ITEMS (N)
  • Consultation (1 hour)   ₹3,000 · service
Total: N products · N active plans · N add-ons · N items
Inactive plans (N)
```

## 3. Rules

- Active plans grouped under their `product_id`; inactive plans only counted at the bottom. Skip a product with no plans unless the filter names it.
- With a filter, show only matching products, plans, add-ons and items (name or code, any case); no match: "Nothing matching '[filter]' — showing the full catalog".
- **No products or plans** (invoice-only business): skip PRODUCTS & PLANS and ADD-ONS with one line "No subscription plans; this business sells through items." and show ITEMS.
- Nothing at all: "The catalog is empty." Then offer to set it up (the onboarding workflow).
- Read-only: no catalog changes.
