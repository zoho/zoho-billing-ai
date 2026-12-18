---
name: why-customers-cancel
description: >-
  Why subscription customers left: chose to leave or failed payment, reason, tenure,
  plan, MRR lost and what to fix, any period or month. Read-only. Use for "why did
  customers cancel", "churn analysis", "cancellation reasons", "voluntary vs
  involuntary churn". Not for customers not yet gone (use save-at-risk-customers),
  offers (use win-back-offers) or overall numbers (use business-performance).
argument-hint: "[organization] [last-month | this-month | this-quarter | this-year]"
---

# Why Customers Cancel

Turns a list of cancellations into answers: why customers left, which losses were preventable, what to fix and who is worth winning back. Read-only: never contacts customers, applies coupons or reactivates subscriptions.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Churn_Breakdown_Report` | Read | 2 |
| `ZohoBilling_Get_MRR_Report` | Read | 2 (MRR lost) |
| `ZohoBilling_Get_Churned_Subscriptions_Report` | Read | 3 |
| `ZohoBilling_Get_Involuntary_Churn_Details_Report` | Read | 4 (only if failed-payment churn > 0) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Workflow

Period: `last-month` (default), `this-month`, `this-quarter`, `this-year` (the organization's financial year: say which dates), or a named month or date range ("September", "Jul 1 to Sep 30"). A current period is partial: say so.

General questions ("what churn rate is normal?", "how do I win back customers who left on price?"): answer from [churn-playbook.md](references/churn-playbook.md) without calling Zoho Billing, then offer to check their numbers. Read it only for such questions.

**Open**: "Here's why customers left <organization> in <period>, and who to win back. This only reads."

### 1. Organization

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named organization, else `is_default_org: true`. State name and `mode` in one line. Lookup fails → report, stop. Keep `organization_id`, `name`, `currency_code`.

### 2. Churn rate, chose vs failed payment

`ZohoBilling_Get_Churn_Breakdown_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastThreeMonths", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
`data.churn_breakdown`: first list = % who **chose to leave** per month, second = % **lost to failed payments**; `data.comparison_total` = total churn %. Note the trend across full months.

**MRR lost**: `ZohoBilling_Get_MRR_Report` with the same arguments (`SubscriptionDate.LastTwelveMonths` when the period is older than three months or is a year). Sum `churn_mrr` (≤ 0) of `data.growth_mrr[]` over the months in the period: this is the recurring revenue lost. Use it for every "lost" figure in the headline; the Step 3 amount is the **billed value** of the cancelled subscriptions (yearly plans count a year) and is labelled so.

### 3. Every cancellation in the period

`ZohoBilling_Get_Churned_Subscriptions_Report` (`filter_by`: `CancelledDate.PreviousMonth`, `.ThisMonth`, `.ThisQuarter` or `.ThisYear`; a named month or range → `"filter_by": "CancelledDate.CustomDate", "from_date": "<yyyy-mm-dd>", "to_date": "<yyyy-mm-dd>"`, tested live 2026-12):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "CancelledDate.PreviousMonth", "select_columns": [{"field": "subscription_number", "group": "subscriptions"}, {"field": "customer_name", "group": "subscriptions"}, {"field": "product_name", "group": "subscriptions"}, {"field": "plan_name", "group": "subscriptions"}, {"field": "amount", "group": "subscriptions"}, {"field": "cancellation_reason", "group": "subscriptions"}, {"field": "ltv", "group": "subscriptions"}, {"field": "ltd", "group": "subscriptions"}], "page": 1, "per_page": 50, "response_option": 1}}
```
- `page_context.total` (cancellations) and `page_context.sum_columns.subscriptions.amount` (billed value) cover the whole period.
- Rows in `subscriptions[]`; count each `subscription_number` once.
- **One page only** (the report cannot sort by value or group). `total` > 50 → say once: "Groups are based on the latest 50 of <total> cancellations; totals cover all of them."
- `total` 0 → "No customers cancelled in <period>." Unless the period includes this month, run the same call once with `CancelledDate.ThisMonth`, report briefly, stop. If the organization has no subscriptions at all, say churn applies only to subscriptions and suggest **business-performance**.

### 4. Failed payments (only if Step 2 shows failed-payment churn > 0 in the period)

`ZohoBilling_Get_Involuntary_Churn_Details_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.PreviousMonth", "page": 1, "per_page": 25, "response_option": 1}}
```
Match `filter_by` to the period. Mark `subscription_number`s in `churn_details[].subscriptions[]` as **Failed payment**; `page_context.sum_columns.amount` = billed value lost to failed payments.

### 5. Classify and show

**Reason group** per cancellation:

| Group | When | Preventable? |
|---|---|---|
| Failed payment | Listed in Step 4 | Often |
| Price | price, expensive, cost, budget, cheaper | Often |
| Missing features | feature, missing, doesn't support, doesn't meet, not meet my needs | Sometimes |
| Went to a competitor | competitor, switching, another tool, moved to, alternative, better option | Sometimes |
| Not using it | not using, no longer need, didn't use | Often |
| Temporary | temporary, season, travel, pause, break | Often |
| Business closed | closed, closing, shut down, shutting down, out of business, winding up | Rarely |
| Bad experience | support, bug, problem, slow, issue | Often |
| No reason given | empty `cancellation_reason` | — |

First match wins, top to bottom; match lower-cased text, with and without apostrophes. These groups line up with `reason_taxonomy` in `config/retention-matrix.yaml`, which win-back-offers uses (Missing features and Went to a competitor both map to `feature_gap`); when you add a keyword here, add it there too.

**Tenure group** from `ltd` (days): **Left early** < 60 · **Mid-term** 60–179 · **Long-time** ≥ 180.

**Summary** (≤ 4 lines, organization currency):
> **<organization> · <period>: <total> cancellations, <MRR lost> MRR lost** (billed value <amount>)
> Churn <latest full month %> (<up/down> from <earlier %>) · <x>% chose to leave · <y>% failed payments (<failed value> lost)
> Biggest group: <group> (<n>, <z>%)

With fewer than 20 subscriptions, add that one cancellation moves the rate a lot.

**Why they left**: `Group | Customers | Billed value | Share | Preventable?`. Over half **No reason given** → lead with the tenure table and add: "Turn on cancellation reasons: Settings → Subscriptions → Cancellation Preferences."

**By product and plan**: top 3 `product_name` / `plan_name` pairs by cancellations, one line each (count, value); bold one holding > 70%.

**What to fix** — 3 to 4 findings, one action each:

| If | Say | Action |
|---|---|---|
| Many **Left early** | They leave before getting value | Improve the first weeks: welcome call, setup guide, day-14 check-in |
| **Price** a top reason | Price pushes customers out | Offer a smaller plan, annual discount or pause instead of cancel |
| **Failed payment** > 30% of churn | A payment-operations problem, not product | Review dunning and card-expiry emails (**failed-payments**) |
| One plan/product dominates | It is not meeting expectations | Review what it includes and how it is sold |
| **Long-time** customers leaving | Loyal customers are slipping | Ask them what changed |
| Churn rising | The trend is worsening | Act on scheduled cancellations before they go (**save-at-risk-customers**) |

### 6. Win-back list

Up to 5 customers by `ltv` (highest first), skipping **Business closed**; each customer once (their most valuable subscription). One numbered line each:

`1. <customer> · <plan> · <ltv> lifetime value · <ltd> days · <tenure group> → <approach>`

Approach: **Failed payment** → a card-update or payment link, they did not mean to leave; **Price** → a discount or smaller plan; **Temporary** → a reminder when they planned to return; **Missing features** → tell them when it ships; **Long-time, no reason** → a personal call; **Left early** → a guided restart.

**Close**: "For a concrete offer per customer from your retention matrix, use **win-back-offers**; for customers not yet gone, **save-at-risk-customers**."

## Rules

- **Short page**: summary, one table, top 3 product/plan lines, 3–4 findings, win-back list. No per-customer table of all cancellations; win-back shows name, plan and value only, no email or payment details.
- **Only live Zoho Billing data** from this conversation; failed call → say so, skip that part.
- At most 4 report calls (plus the one this-month check); reuse for follow-ups. Tables ≤ 5 short columns.
- `amount` is the billing amount (yearly plans are yearly): call it "billed value", never MRR. MRR lost comes only from the MRR report.

## Known limits

Tested live: Step 3 with these `select_columns` (rows and totals). The breakdown and involuntary-details calls are unchanged from the tested earlier version.
