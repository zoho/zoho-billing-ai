---
name: expansion-opportunities
description: >-
  Customers who have outgrown their plan (high usage, repeated add-ons), with the higher
  plan to propose and the expansion MRR. Use for "upsell opportunities", "who should
  upgrade", "expansion revenue". Not for renewals (use renewals-this-week) or plan
  prices (use catalog-browser).
---

# Upsell Candidates

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Usage_Record_Details_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Sales_by_Addon_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Sales_Details_by_Addon_Report` | Read | Fetch 2b |
| `ZohoBilling_Get_Subscriptions_Report` | Read | Fetch 3 |
| `ZohoBilling_List_all_Plans` | Read | Fetch 4 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

## Fetch (1, 2, 3, 4 in parallel)

1. `Get_Usage_Record_Details_Report`, last 3 months in one call (`usage_records_details[]`: `subscription_number`, `customer_name`, `drawdown_name`, `total_usage`, `start_date`; bucket by month yourself):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<YYYY-MM-01, 2 months ago>", "to_date": "<today>", "page": 1, "per_page": 200}}
```
2. `Get_Sales_by_Addon_Report` (`sales[]`: `addon_id`, `addon_name`, `quantity`, `amount`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.ThisYear", "page": 1, "per_page": 200}}
```
2b. Only for add-ons with `quantity` ≥ 3: `Get_Sales_Details_by_Addon_Report` (`sales[]`: `customer_id`, `customer_name`, `quantity`, `amount`) — same JSON plus `"addon_id": "<addon_id>"`.
3. `Get_Subscriptions_Report` (current plan and `amount` per subscription, `subscriptions[]`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.ThisYear", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
4. `List_all_Plans` (upgrade targets):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "PlanStatus.ACTIVE", "page": 1, "per_page": 200}}
```

Paginate while `page_context.has_more_page` is true.

## Signals (any one flags a candidate)

- Usage > 80% of plan limit for 2+ consecutive months, or usage growth > 30% MoM for 2+ months
- Same add-on bought 3+ times by one customer
- Seat/user count within 2 of the plan maximum

## Output

```
Upsell Candidates — [date]   (N candidates · $XX,XXX expansion MRR potential)
 #  Customer      Current Plan     Signal                  Target Plan
 1  Acme Corp     Starter ($79)    Usage 94% · 3 mo trend  Professional ($199)
 2  Beta Inc      Pro ($199)       Storage add-on ×5       Enterprise ($499)
Total expansion MRR if all convert: $XX,XXX/month
```
The signal must cite the specific evidence.

## Constraints

- Propose only plans present in `List_all_Plans`; upsell only, never a downgrade.
- Expansion MRR per candidate = target plan price − current plan price.
- No usage data and no repeat add-on buys: "No clear upsell signals — usage tracking may not be enabled in Zoho Billing."
- Propose-only: no quotes created, no plan changes.
