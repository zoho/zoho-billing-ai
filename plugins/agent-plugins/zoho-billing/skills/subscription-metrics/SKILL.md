---
name: subscription-metrics
description: >-
  Subscription metrics from Zoho Billing: MRR movement with quick ratio, ARR (gross vs
  net, QoQ/YoY trend) and NRR with retention cohorts; one metric or all. Use for "what
  drove MRR", "quick ratio", "what's our ARR", "what's our NRR", "retention cohorts".
  Not for the one-page business snapshot (use business-performance) or why customers
  left (use why-customers-cancel).
argument-hint: "[mrr | arr | nrr | all] [period — e.g. 'last month', 'Q1 2026']"
---

# Subscription Metrics

MRR waterfall and quick ratio, ARR trajectory, and NRR with cohorts. Run **only the metric asked for** (MRR, quick ratio → MRR; ARR; NRR, retention, cohorts → NRR); "all", "SaaS metrics" or no metric named → all three, one section each, then a three-line summary. Read-only. Subscription businesses only.

## Tools

| Tool | Read/Write | Metric |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_List_all_Subscriptions` | Read | Setup (subscription check) |
| `ZohoBilling_Get_MRR_Report` | Read | MRR |
| `ZohoBilling_Get_Gross_MRR_Report` | Read | MRR |
| `ZohoBilling_Get_Gross_ARR_Report` | Read | ARR |
| `ZohoBilling_Get_Net_Revenue_Retention_Rate_Report` | Read | NRR |
| `ZohoBilling_Get_Subscription_Retention_Rate_Report` | Read | NRR |
| `ZohoBilling_Get_Revenue_Retention_Cohort_Report` | Read | NRR |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Setup

**Organization:** ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`. If several orgs exist and none is named or default, ask which one.

**Subscription check** (in parallel with the fetches): `ZohoBilling_List_all_Subscriptions` — read `page_context.total`:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "response_option": 3}}
```
If it is 0, open with: "<org> has no subscriptions, so MRR, ARR and NRR don't apply." Suggest **business-performance** for sales and cash, and stop.

## MRR (waterfall + quick ratio)

**Period:** this month by default. Fetch the current AND the prior comparable period in one call: `from_date` = first day of the prior period, `to_date` = last day of the current period. If the period is unclear, ask.

Call `ZohoBilling_Get_MRR_Report` and `ZohoBilling_Get_Gross_MRR_Report` in parallel, same arguments:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<prior period start>", "to_date": "<current period end>", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
Read `data.growth_mrr[]` (one row per month): `previous_mrr`, `new_mrr`, `expansion_mrr`, `reactivation_mrr`, `contradiction_mrr` (= contraction; ≤ 0), `churn_mrr` (≤ 0), `net_new`, `net_mrr`. Split rows into prior and current period; per period sum the movements, take `previous_mrr` of its first month and `net_mrr` of its last. From `data.gross_mrr_breakdown[]` take the last month's `gross_mrr` and `discount_mrr`.

**MRR continuity check.** Each month's `previous_mrr` must equal the prior month's `net_mrr`. A gap larger than `mrr_continuity_tolerance` for the organization's currency (`config/report-checks.yaml` ([../../config/report-checks.yaml](../../config/report-checks.yaml))) → one line: "⚠ MRR does not carry over from <month> to <month>: <gap>. Zoho's month-to-month figures don't add up here; growth across this gap is approximate." Never hide or smooth the gap.

**Quick ratio** per period = (new + expansion + reactivation) ÷ |contraction + churn|; "N/A (no losses)" if the denominator is 0. Zoho's own quick-ratio report omits reactivation, so do not call it; say "includes reactivation" once if reactivation > 0. Verdict: > 4 🟢 Efficient · 2–4 🟡 Growing · 1–2 🟠 Leaky · < 1 🔴 Shrinking. Trend: **accelerating** if it rose, **slowing** if it fell (⚠ if it dropped a band: "check for a churn spike or an expansion slowdown"). > 10: note that a small loss base inflates it.

Output: waterfall, quick ratio, health, biggest driver/drag and discount gap per [references/output-format.md](references/output-format.md).

## ARR (gross vs net, trend)

`ZohoBilling_Get_Gross_ARR_Report`, from the first day of the month 23 months ago to the end of this month (widen if asked):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<YYYY-MM-01, 23 months ago>", "to_date": "<last day of this month>", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
Read `data.gross_arr_breakdown[]`: `date`, `net_arr`, `discount_arr`, `gross_arr`. Current ARR = latest `net_arr`; QoQ vs 3 months earlier; YoY vs 12 months earlier. Trajectory: 🟢 Accelerating (YoY > 20% or QoQ rate rising) · 🟡 Steady (YoY 5–20%) · 🔴 Decelerating (YoY < 5% or negative). Report gross and net separately; ⚠ if the discount gap is > 15% of gross. Fewer than 12 months of non-zero ARR: run-rate and QoQ only, note "< 12 months history".

## NRR (retention + cohorts)

Default `SubscriptionDate.LastTwelveMonths`; other `filter_by` values (prefix `SubscriptionDate.`): `ThisMonth`, `ThisQuarter`, `ThisYear`, `PreviousMonth`, `PreviousQuarter`, `PreviousYear`, `LastThreeMonths`, `CustomDate` (+ `from_date`/`to_date`). In parallel:

1. `ZohoBilling_Get_Net_Revenue_Retention_Rate_Report` and `ZohoBilling_Get_Subscription_Retention_Rate_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastTwelveMonths", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
2. `ZohoBilling_Get_Revenue_Retention_Cohort_Report` (`no_of_months`: 6, 12, 18 or 24):
```json
{"query_params": {"organization_id": "<org>", "cohort_type": "relative", "no_of_months": 12}}
```
Read `data.net_revenue_retention_rate_breakdown[]` (`previous_mrr`, `expansion_mrr`, `contradiction_mrr`, `churn_mrr`, `net_revenue_retention_rate`, `gross_revenue_retention_rate`), `data.subscription_retention_rate[]`, `data.revenue_retention_cohort` (rows per `data.cohort_months[]`).

Output: **NRR XX%** (🟢 > 110% · 🟡 100–110% · 🔴 < 100%) with GRR beside it · bridge Starting MRR → +Expansion → −Contraction → −Churn → Ending · subscriber (count) retention next to NRR (a gap means downgrades or ARPU compression) · weakest cohort month with one sentence why. NRR = (Start + Exp − Contr − Churn) ÷ Start; never conflate with GRR. NRR > 150%: check for anomalies first. < 3 months of data: "insufficient history — showing available period". Empty cohorts: skip with a note.

## Rules

- Use Zoho's figures; show 0 for null components, never omit a row; never estimate.
- Partial current period: label it "Dec 1–14 (to date)". No prior data: current period only, say so. All zeros: "No subscription activity in this period."
- Read-only: no write actions.
