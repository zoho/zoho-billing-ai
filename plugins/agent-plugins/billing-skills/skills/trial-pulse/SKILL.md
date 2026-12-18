---
name: trial-pulse
description: >-
  Active trials, soonest ending first: days left, conversion likelihood and a nudge
  each; pass N for trials ending within N days. Use for "trials expiring", "active
  trials", "which trials to follow up", "how are trials converting". Not for paid
  renewals (use renewals-this-week).
argument-hint: "[days — e.g. '7' for trials ending within 7 days; default all]"
---

# Trial Pulse

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Active_Trials_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Trial_Conversion_Report` | Read | Fetch 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
If `$ARGUMENTS` is a number N, keep only trials with `trial_remaining_days` ≤ N (N = 7 may use `"filter_by": "ActiveTrialStatus.TrialExpiringNext7Days"` instead).

## Fetch (run in parallel)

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

## Constraints

- Score is an approximation; say so when asked.
- Propose-only: no emails, extensions, conversions or subscription changes.
- Zero active trials: "No active trials right now." No baseline: say so and score without it.
