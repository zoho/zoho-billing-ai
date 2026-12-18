---
name: mrr-growth
description: >-
  MRR movement (new, expansion, reactivation, contraction, churn) vs the prior period,
  with the quick ratio and a growth-quality verdict. Use for "what drove MRR", "MRR
  waterfall", "quick ratio", "is our growth healthy". Not for the business snapshot (use
  business-performance), ARR (use arr-snapshot) or NRR (use nrr-check).
argument-hint: "[period — e.g. 'last month' or 'Q1 2026']"
---

# MRR Growth

MRR waterfall for a period vs the prior one, with the quick ratio and its verdict. Read-only.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_MRR_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Gross_MRR_Report` | Read | Fetch 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`. If several orgs exist and none is named or default, ask which one.

**Period:** this month by default. Fetch the current period AND the prior comparable period in one call: `from_date` = first day of the prior period, `to_date` = last day of the current period (e.g. this month → first day of last month to last day of this month; this quarter → first day of last quarter to end of this quarter). If the period is unclear, ask before calling.

## Fetch (in parallel)

1. `ZohoBilling_Get_MRR_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<prior period start>", "to_date": "<current period end>", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
2. `ZohoBilling_Get_Gross_MRR_Report`, same arguments.

Read `data.growth_mrr[]` (one row per month): `previous_mrr`, `new_mrr`, `expansion_mrr`, `reactivation_mrr`, `contradiction_mrr` (= contraction; ≤ 0), `churn_mrr` (≤ 0), `net_new`, `net_mrr`. Split the rows into the prior and current period; per period sum the movements, take `previous_mrr` of its first month and `net_mrr` of its last. From `data.gross_mrr_breakdown[]` take the last month's `gross_mrr` and `discount_mrr`.

## Quick ratio

Per period: **(new + expansion + reactivation) ÷ |contraction + churn|**. If contraction + churn = 0, show "N/A (no losses)". Zoho's own quick-ratio report leaves reactivation out, so do not call it; say "includes reactivation" once if reactivation > 0.

| Ratio | Verdict |
|---|---|
| > 4 | 🟢 Efficient: gains far exceed losses |
| 2–4 | 🟡 Growing: healthy, losses manageable |
| 1–2 | 🟠 Leaky: losses absorb much of the gain |
| < 1 | 🔴 Shrinking: losses exceed gains |

Add the trend vs the prior period: **accelerating** if the ratio rose, **slowing** if it fell (⚠ if it dropped a band: "check for a churn spike or an expansion slowdown"). Ratio > 10: note that a small loss base inflates it.

## Output

Waterfall per [references/output-format.md](references/output-format.md): rows Previous MRR → + New → + Expansion → + Reactivation → − Contraction → − Churn → **Net MRR**, each with current · prior · Δ · Δ%. Then:

- **Quick ratio:** current (prior) · verdict · accelerating/slowing
- **Health:** 🟢/🟡/🔴 per output-format.md
- **Biggest driver / drag:** one sentence
- **Discount gap:** if `gross_mrr` exceeds `net_mrr` by > 20%, add the ⚠ discount-leakage line

## Rules

- Use Zoho's figures; show 0 for null components, never omit a row. Never estimate.
- Partial current period: label it "Dec 1–14 (to date)".
- No prior data (new org): show the current period only and say so. All zeros: "No subscription activity in this period."
- Read-only: no write actions.
