---
name: churn-classifier
description: >-
  Read-only analysis of why Zoho Billing subscribers left: chose vs failed payment,
  reason, tenure, plan, value lost per group and what to fix. Use for "why did
  customers cancel", "churn analysis", "voluntary vs involuntary churn",
  "cancellation reasons". Not for customers not yet gone (use revenue-at-risk),
  per-customer win-back offers (use retention-agent) or overall business numbers
  (use business-performance).
argument-hint: "[organization] [last-month | this-month | this-quarter | this-year]"
---

# Churn Classifier

Read-only. Never contacts customers, applies coupons or reactivates subscriptions; no per-customer offers.

Period: `last-month` (default), `this-month`, `this-quarter`, `this-year` (the org's financial year: say which dates).

General questions ("what churn rate is normal?"): answer from [churn-playbook.md](references/churn-playbook.md) without calling Zoho Billing, then offer to check their numbers. Not read during a normal run. Read that file only for such questions.

**Open**: "Here's why customers left <organization> in <period>. This only reads."

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Churn_Breakdown_Report` | Read | 2 |
| `ZohoBilling_Get_Churned_Subscriptions_Report` | Read | 3 |
| `ZohoBilling_Get_Involuntary_Churn_Details_Report` | Read | 4 (only if failed-payment churn > 0) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Workflow

### 1. Organization and period

Id given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named org, else `is_default_org: true`. State name and `mode` (test/live) in one line. Lookup fails → report, stop. Keep `organization_id`, `name`, `currency_code`.

Step 3 `filter_by`: `CancelledDate.PreviousMonth` (default), `.ThisMonth`, `.ThisQuarter` or `.ThisYear`. A current period is partial: say so.

### 2. Churn rate, chose vs failed payment

`ZohoBilling_Get_Churn_Breakdown_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastThreeMonths", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
`data.churn_breakdown`: first list = % who **chose to leave** per month, second = % **lost to failed payments**; `data.comparison_total` = total churn %. Note the trend across full months.

### 3. Every cancellation in the period

`ZohoBilling_Get_Churned_Subscriptions_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "CancelledDate.PreviousMonth", "select_columns": [{"field": "subscription_number", "group": "subscriptions"}, {"field": "product_name", "group": "subscriptions"}, {"field": "plan_name", "group": "subscriptions"}, {"field": "amount", "group": "subscriptions"}, {"field": "cancellation_reason", "group": "subscriptions"}, {"field": "ltd", "group": "subscriptions"}], "page": 1, "per_page": 50, "response_option": 1}}
```
- `page_context.total` (cancellations) and `page_context.sum_columns.subscriptions.amount` (value lost) cover the whole period.
- Rows in `subscriptions[]`; count each `subscription_number` once.
- **One page only** (report cannot sort by value or group). `total` > 50 → say once: "Groups are based on the latest 50 of <total> cancellations; totals cover all of them."
- `total` 0 → "No customers cancelled in <period>." Unless the period includes this month, run the same call once with `CancelledDate.ThisMonth`, report briefly, stop.

### 4. Failed payments (only if Step 2 shows involuntary churn > 0 in the period)

`ZohoBilling_Get_Involuntary_Churn_Details_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.PreviousMonth", "page": 1, "per_page": 25, "response_option": 1}}
```
Match `filter_by` to the period. Mark `subscription_number`s in `churn_details[].subscriptions[]` as **Failed payment**; `page_context.sum_columns.amount` = value lost to failed payments.

### 5. Classify and show

**Reason group** per cancellation:

| Group | When | Preventable? |
|---|---|---|
| Failed payment | Listed in Step 4 | Often |
| Price | price, expensive, cost, budget, cheaper | Often |
| Missing features | feature, missing, need, doesn't support | Sometimes |
| Went to a competitor | competitor, switching, another tool, moved to | Sometimes |
| Not using it | not using, no longer need, didn't use | Often |
| Temporary | temporary, season, travel, pause, break | Often |
| Business closed | closed, shut down, out of business | Rarely |
| Bad experience | support, bug, problem, slow, issue | Often |
| No reason given | empty `cancellation_reason` | — |

**Tenure group** from `ltd` (days): **Left early** < 60 · **Mid-term** 60–179 · **Long-time** ≥ 180.

**Summary** (≤ 4 lines, org currency):
> **<organization> · <period>: <total> cancellations, <amount> subscription value lost**
> Churn <latest full month %> (<up/down> from <earlier %>) · <x>% chose to leave · <y>% failed payments (<failed value> lost)
> Biggest group: <group> (<n>, <z>%)

**Why they left**: `Group | Customers | Value lost | Share | Preventable?`. Over half **No reason given** → lead with the tenure table and add: "Turn on cancellation reasons: Settings → Subscriptions → Cancellation Preferences."

**By product and plan:** top 3 `product_name` / `plan_name` pairs by cancellations, one line each (count, value); bold one holding > 70%.

**What to fix** — 3 to 4 findings, one action each:

| If | Say | Action |
|---|---|---|
| Many **Left early** | They leave before getting value | Improve the first weeks: welcome call, setup guide, day-14 check-in |
| **Price** a top reason | Price pushes customers out | Offer a smaller plan, annual discount or pause instead of cancel |
| **Failed payment** > 30% of churn | A payment-operations problem, not product | Review dunning and card-expiry emails |
| One plan/product dominates | It is not meeting expectations | Review what it includes and how it is sold |
| **Long-time** customers leaving | Loyal customers are slipping | Ask them what changed |
| Churn rising | The trend is worsening | Act on scheduled cancellations before they go |

**Close** with one line: "For win-back offers per customer, use `retention-agent`; for customers not yet gone, **'Which customers am I about to lose?'** (`/billing-skills:revenue-at-risk`)."

## Rules

- **Short page**: summary, one table, top 3 product/plan lines, 3–4 findings, closing line. No per-customer list.
- **Only live Zoho Billing data** from this conversation; failed call → say so, skip that part.
- Fewer than 20 subscriptions: one cancellation moves the rate a lot. No subscriptions: churn applies only to subscriptions; suggest `/billing-skills:business-performance`.
- At most 4 report calls; reuse for follow-ups. Tables ≤ 5 short columns.
- `amount` is the billing amount (yearly plans are yearly): "subscription value lost", not monthly revenue.
