---
name: recommend-plan
description: >-
  Guided selling: match a customer's needs and budget to the best Zoho Billing plan
  and add-ons, with a cheaper option and its missing features, and extras they did not
  ask for. Read-only. Use for "which plan fits this customer", "what should I sell
  them". Not for listing the catalog (use onboarding-guide) or creating the quote (use
  new-sale).
argument-hint: "[organization] [customer needs: users, features, billing frequency, budget]"
---

# Recommend Plan

Finds the plan that covers everything a customer needs at the lowest price, so a salesperson neither loses the deal by leaving out a feature nor loses the customer by quoting too much. Read-only: never creates a quote or changes the catalog.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_List_all_Plans` | Read | 3 |
| `ZohoBilling_List_all_Addons` | Read | 3 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

Every call after Step 1 includes `"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}`. Limits: `config/selling-rules.yaml` ([../../config/selling-rules.yaml](../../config/selling-rules.yaml)), section `recommend_plan`; never hardcode them. If the file is missing, compare at most 3 plans and drop any plan over budget.

**Open**: "Here's the plan that fits <customer> best. This only reads." **Close** with what is not done: **"Create a quote for this plan"** (new-sale).

## Workflow

### 1. Organization

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `currency_code`; say which organization in one line.

### 2. The needs

From the request, list: **must-have** features or limits (users, seats, storage, API, support level, integrations), **nice-to-have**, billing frequency (monthly or yearly), quantity, budget per period. Anything missing that changes the answer (quantity, frequency, budget): ask once, all in one question, offering "skip" for each. Never invent a need.

### 3. Fetch (in parallel)

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "PlanStatus.ACTIVE", "page": 1, "per_page": 50}}
```
Page while `page_context.has_more_page` (50 a page keeps replies small).
`ZohoBilling_List_all_Plans` with the JSON above (tested live 2026-12). Per plan: `plan_code`, `name`, `product_name`, `recurring_price`, `interval`, `interval_unit`, `pricing_scheme`, `price_brackets`, `trial_period`, `setup_fee`, `feature_details.features[]`, `description`, `store_description`, `addons[]` (`name`, `addon_code`).

`ZohoBilling_List_all_Addons` with the same JSON and `"filter_by": "AddonStatus.ACTIVE"`: `addon_code`, `name`, `type` (recurring / one_time), `price_brackets`, `description`.

Paginate while `page_context.has_more_page`. No active plans: "No subscription plans to compare; this business sells through items." and stop.

### 4. Match

Per plan, the features it offers = `feature_details.features[]`, else what `description` and `store_description` state, else only its name and price. Mark each must-have **covered** (stated), **by add-on** (an add-on linked to the plan in `addons[]` states it), or **not shown** (nothing states it; never assume it is included).

Price for the customer's quantity and frequency: `recurring_price` × quantity for `unit`, the matching bracket for `tier`/`volume`/`package`, `recurring_price` for `flat`; add needed add-ons; convert to the asked frequency only to compare (say "≈").

- **Best fit**: covers every must-have (plan or add-on) at the lowest price. Over budget by up to `over_budget_tolerance_pct` → keep, labelled "over budget by <amount>".
- **Cheaper option**: the next lower-priced plan, with each must-have it misses named (under-sell risk).
- **Over-sell check**: for the best fit, the features the customer did not ask for; if a lower plan covers every must-have without them, say so.
- None covers every must-have: say which need no plan states, and show the closest plan.

### 5. Show it

> **<customer or "This customer">: <best plan> · <price>/<period>**

Then a table (at most `max_plans_compared` plans): `Plan | Price | Covers | Missing`, best fit first. Then numbered lines: add-ons needed with price; trial and setup fee; over-sell note; features marked **not shown** ("check before promising").

If plans have no features set, say once: "Plans have no features listed in Zoho Billing, so this match uses names and descriptions; add features to each plan for sharper matches."

## Rules

- Only Zoho Billing data from this conversation; never promise a feature no plan or add-on states.
- Prices in the plan's currency as returned; never add amounts in different currencies.
- Tables of at most 5 short columns; long text as numbered lines.

## Known limits

Tested live 2026-12: the plan list call. The test organization's plans had empty `feature_details.features`, so feature matching was checked only against names and descriptions.
