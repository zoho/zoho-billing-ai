---
name: trial-conversions
description: >-
  Active trials in Zoho Billing, soonest ending first: days left, conversion
  likelihood and a nudge each, plus the 12-month trial conversion rate. Use for
  "trials expiring", "active trials", "which trials to follow up", "how are trials
  converting". Not for paid renewals (use renewals-and-upgrades) or customers at risk
  of leaving (use save-at-risk-customers).
argument-hint: "[days — e.g. '7' for trials ending within 7 days; default all]"
---

# Trial Conversions

Active trials ranked by end date, each with a conversion score and a nudge. Read-only. Subscription businesses only.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_List_all_Subscriptions` | Read | Setup (subscription check) |
| `ZohoBilling_Get_Active_Trials_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Trial_Conversion_Report` | Read | Fetch 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Setup

**Organization:** ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

If the arguments hold a number N, keep only trials with `trial_remaining_days` ≤ N (N = 7 may use `"filter_by": "ActiveTrialStatus.TrialExpiringNext7Days"` instead).

## Fetch (in parallel)

0. Subscription check: `ZohoBilling_List_all_Subscriptions` — read `page_context.total`:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "response_option": 3}}
```
If it is 0, open with: "<org> has no subscriptions, so there are no trials to track." and stop.

1. `ZohoBilling_Get_Active_Trials_Report` — dates filter when trials started, so use a wide window. Rows in `subscriptions[]`: `customer_name`, `email`, `subscription_number`, `plan_name`, `trial_starts_at`, `trial_ends_at`, `trial_remaining_days`, `payment_method_associated`, `trial_extended_count`.
```json
{"query_params": {"organization_id": "<org>", "filter_by": "ActiveTrialStatus.All", "from_date": "<today-365d>", "to_date": "<today>", "page": 1, "per_page": 200}}
```
2. `ZohoBilling_Get_Trial_Conversion_Report` — baseline rate = Σ`trial_converted_count` ÷ Σ`trial_created_count` over `data.trial_conversion_rate[]` (none created → no baseline).
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastTwelveMonths", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```

Paginate 1 while `page_context.has_more_page` is true. Sort rows by `trial_ends_at` ascending yourself (the report rejects that sort column).

## Conversion likelihood (0–100, heuristic)

Start at 50, then: card on file (`payment_method_associated` = "true") +20 · more than half the trial used +10 · ends in ≤ 7 days +10 · trial already extended −10 · ends in > 21 days −15. Clamp 0–100.

| Score | Nudge |
|---|---|
| ≥ 80 | **Convert now** — conversion offer / reminder before `trial_ends_at` |
| 60–79 | **Targeted offer** — e.g. first-month discount (owner decides the offer) |
| 40–59 | **Sales call** — high-touch |
| < 40 | **Keep warming** — onboarding help; consider an extension near the end |

No card on file and ≤ 3 days left → add "Ask for a payment method" (auto-conversion will fail without one).

## Output

```
Trial Pulse — <org>, <date>   N active trials · baseline conversion XX% (last 12 months)
 #  Customer        Plan          Days left  Ends     Score  Nudge
 1  Delta Logistics Pro Trial 14d  3 ⚠       24 Dec   80     Convert now
Ending ≤7 days: N · 8–14 days: N · 15–30 days: N
```

Mark ≤ 3 days left with ⚠. A row with `trial_remaining_days` < 0: "Expired N days ago, not converted".

## Make it automatic

End with one line unless the user already declined it this session: "Want this every Monday without asking? **automate-tasks** can email you the trials ending that week, with days left on a schedule. Nothing is created until you approve it." On yes, pass automate-tasks the need in one sentence (what, threshold, timing, who gets the email).

## Rules

- The score is an approximation; say so when asked.
- Zero active trials: "No active trials right now." No baseline: say so and score without it.
- Read-only: no emails, extensions, conversions or subscription changes.
