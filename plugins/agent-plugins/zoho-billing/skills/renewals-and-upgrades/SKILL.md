---
name: renewals-and-upgrades
description: >-
  Renewals in the next N days with one motion each, customers who outgrew their plan,
  and cross-sell: plans and add-ons bought together and who to offer them. Use for
  "upcoming renewals", "who should upgrade", "upsell opportunities", "what else can I
  sell them". Not for revenue at risk (use save-at-risk-customers), cancelling
  customers (use win-back-offers) or a new customer's plan (use recommend-plan).
argument-hint: "[renewals | upgrades | cross-sell | all] [days — default 14]"
---

# Renewals and Upgrades

Three views: **Renewals** (next N days, one motion each), **Upgrades** (customers who have outgrown their plan) and **Cross-sell** (what customers like them also buy). Run only the one asked for; "all" or a general ask ("renewals and upsell", "account review") → all three, in that order. Read-only. Subscription businesses only.

## Tools

| Tool | Read/Write | View |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_List_all_Subscriptions` | Read | Setup (subscription check) |
| `ZohoBilling_Get_Upcoming_Renewal_Details_Report` | Read | Renewals |
| `ZohoBilling_Get_LTV_Report` | Read | Renewals |
| `ZohoBilling_Get_Usage_Record_Details_Report` | Read | Upgrades |
| `ZohoBilling_Get_Sales_by_Addon_Report` | Read | Upgrades, Cross-sell |
| `ZohoBilling_Get_Sales_Details_by_Addon_Report` | Read | Upgrades, Cross-sell |
| `ZohoBilling_Get_Subscriptions_Report` | Read | Upgrades |
| `ZohoBilling_List_all_Plans` | Read | Upgrades, Cross-sell |
| `ZohoBilling_Get_Sales_Details_by_Plan_Report` | Read | Cross-sell |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Setup

**Organization:** ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

**Subscription check** (in parallel with the fetches): `ZohoBilling_List_all_Subscriptions` — read `page_context.total`:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "response_option": 3}}
```
If it is 0, open with: "<org> has no subscriptions, so there are no renewals or plan upgrades to review." Suggest **sales-analysis** for top customers, and stop.

All lists: paginate while `page_context.has_more_page` is true.

## Renewals

Window: next 14 days; a number in the arguments sets N. In parallel:

1. `ZohoBilling_Get_Upcoming_Renewal_Details_Report` (`upcoming_renewal_details[].subscriptions[]`: `renewal_date`, `upcoming_renewal_amount`, `plan_name`, `status`, `payment_mode`). `SubscriptionDate.NextSevenDays` / `NextThirtyDays` also work:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<today>", "to_date": "<today+N>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
2. `ZohoBilling_Get_LTV_Report` (org-level `data.ltv[]`; no per-customer LTV, so compare each renewal's annualised amount with it):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.ThisMonth", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```

**Motion** (first match wins):

| Condition | Motion |
|---|---|
| `status` past due / unpaid, or a recent payment failure | 📞 **Save-call** before renewal (last payment date and failure reason if known) |
| Annualised amount well above org LTV | 📅 **Hold price** |
| Monthly plan, tenure > 6 months, no payment issues | 📆 **Pitch annual** |
| Customer is an upgrade candidate (below), or repeated add-on buys | ⬆ **Pitch upgrade** |
| Otherwise | 📅 **Hold price** |

```
Renewals — Next [N] Days    [date]
Total renewal amount: <cur> XXX,XXX · N subscriptions
 #  Customer      Plan            Amount   Renews   Motion
 1  Acme Corp     Enterprise      USD 4,200   Jul 1    📅 Hold price
By motion: Hold N · Pitch annual N · Pitch upgrade N · Save-call N
```
Only renewals inside the window, largest `upcoming_renewal_amount` first (save-calls listed first among equals); none: "No renewals in the next [N] days". LTV unavailable (no rows, or every `ltv` is 0, which means not enough history, not a zero value): Hold price and say "LTV data unavailable — using conservative motion".

## Upgrades

In parallel (1–4), then 2b:

1. `ZohoBilling_Get_Usage_Record_Details_Report`, last 3 months (`usage_records_details[]`: `subscription_number`, `customer_name`, `drawdown_name`, `total_usage`, `start_date`; bucket by month yourself):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<YYYY-MM-01, 2 months ago>", "to_date": "<today>", "page": 1, "per_page": 200}}
```
2. `ZohoBilling_Get_Sales_by_Addon_Report` (`sales[]`: `addon_id`, `addon_name`, `quantity`, `amount`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.ThisYear", "page": 1, "per_page": 200}}
```
2b. Only for add-ons with `quantity` ≥ 3, the top 5 by `quantity` (say how many more qualified): `ZohoBilling_Get_Sales_Details_by_Addon_Report` (`sales[]`: `customer_id`, `customer_name`, `quantity`, `amount`) — same JSON plus `"addon_id": "<addon_id>"`.
3. `ZohoBilling_Get_Subscriptions_Report` (current plan and `amount`, `subscriptions[]`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.ThisYear", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
4. `ZohoBilling_List_all_Plans` (upgrade targets):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "PlanStatus.ACTIVE", "page": 1, "per_page": 50}}
```
Page while `page_context.has_more_page` (50 a page keeps replies small).

**Signals** (any one flags a candidate): usage > 80% of plan limit for 2+ consecutive months, or usage growth > 30% MoM for 2+ months · same add-on bought 3+ times by one customer · seat/user count within 2 of the plan maximum.

```
Upgrade Candidates — [date]   (N candidates · <cur> XX,XXX expansion MRR potential)
 #  Customer      Current Plan     Signal                  Target Plan
 1  Acme Corp     Starter (USD 79)    Usage 94% · 3 mo trend  Professional (USD 199)
Total expansion MRR if all convert: <cur> XX,XXX/month
```
The signal cites the specific evidence. Propose only plans in `List_all_Plans`; upgrades only, never a downgrade. Expansion MRR = target plan price − current plan price. No usage data and no repeat add-on buys: "No clear upgrade signals — usage tracking may not be enabled in Zoho Billing."

## Cross-sell

Limits: `config/selling-rules.yaml` ([../../config/selling-rules.yaml](../../config/selling-rules.yaml)), section `cross_sell`; never hardcode them. If the file is missing, look back 365 days, need 10 customers and 30%, and read at most 20 plans and 20 add-ons. `<from>` = today − `lookback_days`.

1. Products: `ZohoBilling_List_all_Plans` (Upgrades call 4) and `ZohoBilling_Get_Sales_by_Addon_Report` (Upgrades call 2 with `"filter_by": "TransactionDate.CustomDate", "from_date": "<from>", "to_date": "<today>"`).
2. Buyers of each product, one call each (up to `max_plans_read` plans, then the `max_addons_read` add-ons with the most `quantity`), in parallel batches of four:
   - `ZohoBilling_Get_Sales_Details_by_Plan_Report` (tested live 2026-12; `sales[]`: `customer_id`, `customer_name`, `quantity`, `amount`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<from>", "to_date": "<today>", "plan_id": "<plan_id>", "page": 1, "per_page": 200}}
```
   - `ZohoBilling_Get_Sales_Details_by_Addon_Report`: the same JSON with `"addon_id": "<addon_id>"` instead of `plan_id`.
   Page while `has_more_page`. Skip rows with `amount` 0. If a limit cut the list, say how many were left out.
3. Count per product the customers who bought it; per pair (A, B) the customers who bought both. Keep a pair when customers(A) ≥ `min_customers_with_first` and both(A, B) ÷ customers(A) ≥ `min_share_pct`%. Compare with B's share of all customers counted: show only pairs where the share with A is higher.

```
Cross-sell — last [N] days   (N pairs · N customers to offer)
 #  Bought A          Also buy B         Share            vs all
 1  Pro Plan          Extra Storage      62 of 88 (70%)   25%
```
Then, per pair, the customers who have A and not B (largest `amount` of A first, at most 10 each) as numbered lines: "<customer>: offer <B> (<price>)". Prices from `List_all_Plans` / the add-on rows. No pair passes: "Not enough sales history to find products bought together (needs <min_customers_with_first> buyers of a product)."

The share is how often they were bought together, not proof that offering B will sell. To act, **"Upgrade <customer> to <plan>"** or **"Add <add-on> to <customer>'s subscription"** (manage-subscriptions).

## Make it automatic

End with one line unless the user already declined it this session: "Want this every morning without asking? **automate-tasks** can email you high-value renewals due in the next 5 days (amount above a figure the user names), so you can call them first on a schedule. Nothing is created until you approve it." On yes, pass automate-tasks the need in one sentence (what, threshold, timing, who gets the email).

## Rules

- Read-only: no subscription or plan changes, no quotes or emails.
