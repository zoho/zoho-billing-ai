---
name: business-health-orchestrator
description: >-
  Monthly business review in Zoho Billing: month-to-date vs the same days last
  month across sales, collections and subscription growth, as one report with
  narrative and visual dashboard. Read-only. Use for "monthly business review",
  "month-to-date vs last month", "full business analysis" or "business review
  dashboard". Not for a one-page snapshot (use
  /billing-skills:business-performance) or one metric like MRR movement (use
  /billing-skills:mrr-growth).
---

# Business Health Orchestrator

Delivers a **Markdown report file** and a **visual dashboard** via
`mcp__visualize__show_widget`. **Propose-only**: no create, update or delete
calls. Ever.

**Running steps**: run each step that names another skill as that skill, with the Skill tool and its full name (`analyst-agent:collection-performance-analysis`, `analyst-agent:sales-performance-analysis`, `analyst-agent:subscription-growth-analysis`), not by reading its file or doing its work here.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |

All other reads happen inside the three pillar skills (see their Tools tables).

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Step 1 — Pre-flight

**Organization**: unless the user gave an id, call
`ZohoBilling_List_all_Organizations` (no arguments); use the named org, else
`is_default_org: true`. State its name and `mode` (test/live) in one line.

**Date windows** — compute and confirm in one message before any report call:

```
cm_start = 1st of current month      cm_end = today
lm_start = 1st of prior month        lm_end = same day number in prior month
                                     (capped at the prior month's last day)
period_label_cm = "May 1–19"         period_label_lm = "April 1–19"
```

> "I'll compare **May 1–19** vs **April 1–19** (same-period MoM). Different dates, or proceed?"

Custom dates: if the windows differ in length, warn and note it in the report.

**Output path**: `analysis-runs/<YYYY-MM-DD>/business-health-report.md`. If it
exists, ask "overwrite, or save as `-v2`?" Never overwrite silently.

## Step 2 — Run three pillars in parallel

In one turn run `sales-performance-analysis`, `collection-performance-analysis`
and `subscription-growth-analysis`, passing `org_id`, `cm_start`, `cm_end`,
`lm_start`, `lm_end`, both labels, and "don't re-prompt for dates".

Pass `gross_invoiced_cp/pp` from sales to collections so it skips its own
invoice fetch; if they ran in the same turn, compute collection efficiency in a
second pass once the sales figures exist.

Collect from each: `metrics`, `flags`, Markdown section, and the `top_items`,
`top_plans`, `top_products`, `top_countries`, `mrr_decomposition`,
`renewal_failures` arrays.

## Step 3 — Cross-pillar insights

At most **3**, only if present in the data — fabricating is worse than none.
2–3 sentences each, with the numbers and a proposed (not automated) action.

| Pattern | Look for |
|---|---|
| Revenue-Collections gap | Gross invoiced up, collection efficiency down |
| MRR-Revenue mismatch | MRR up, net revenue down (credit notes, downgrades) |
| Activation-Cash lag | Activations surge without more collections (trials/free) |
| Churn-Refund correlation | Churn and refunds both up |
| Concentration double-risk | Top-item and top-country concentration both high |
| Renewal-failure leading indicator | High renewal-failure amount at risk → next month's involuntary churn |
| ARPU-Net Revenue alignment | ARPU up, net revenue flat → fewer customers paying more |

## Step 4 — Markdown report

```markdown
# Business Health Report — <YYYY-MM-DD>
_<period_label_cm> vs <period_label_lm> (same-period MoM) · Organisation: <org_name>_

## Executive Summary
<3–5 sentences of prose. Lead with the biggest number (MRR or net revenue Δ),
one positive, one concern, one action. Every sentence has a number or direction.>

## Cross-Pillar Insights
**<Pattern>** — <2–3 sentences with numbers>   (omit section if none)

<SALES_PERFORMANCE_SECTION>
<COLLECTION_PERFORMANCE_SECTION>
<SUBSCRIPTION_GROWTH_SECTION>

## Flags & Watch Items
- ⚠️ <flag with number>   (serious first)

## Recommended Actions
1. **<Action>** — <who, what, by when, expected outcome>   (max 5, propose-only)

_Generated: <timestamp> · Org: <org_name> · <cm window> vs <lm window>_
```

Rules: thousands separators; percentages to one decimal; no green/amber/red
labels; a pillar with no data says "Insufficient data for <period>". Actions
must be doable today ("Email the 7 customers with repeated payment failures a
card-update link"), not "Monitor churn".

## Step 5 — Dashboard

Call `mcp__visualize__read_me` (modules `["data_viz", "chart", "diagram"]`),
then `mcp__visualize__show_widget` with one self-contained HTML page; all data
embedded as inline JSON from the pillar outputs, no fetches, no localStorage.

Sections:
1. **Header** — title, periods, org, run time; three KPI cards: Net Revenue,
   MRR, Net Subs Growth, each with ▲/▼ Δ vs PP.
2. **Revenue** — grouped bars Gross vs Net (CP, PP); horizontal Top-10 items
   (CP bars with a PP marker); compact Top-10 plans table with Δ.
3. **Collections** — tiles: Total Collected, Collection Efficiency, Refund
   Rate, Failure Rate (each with Δ); grouped bar Payments vs Refunds (CP, PP);
   top-5 renewal failures table (customer | amount at risk | failed date).
4. **Subscriptions** — MRR stacked bar (New / Expansion / Reactivation /
   Contraction / Churned / Net) or a simple PP → CP bar if no decomposition;
   donuts for activations by product and by country (top 5 + Others); top-10
   product and country tables, net-negative rows lightly red.
5. **Cross-pillar insights** — one callout card each (omit if none).
6. **Flags & actions** — two columns.

Style: system-ui, `font-variant-numeric: tabular-nums`, background #F8F9FA,
cards 1px #E2E8F0 radius 8px, positive #16A34A, negative #DC2626, neutral
#64748B, accent #0EA5E9, no purple gradients; Chart.js from cdnjs.cloudflare.com;
works at 1280px down to 900px.

Loading messages: `["Crunching revenue numbers", "Mapping collections health", "Building subscription charts", "Assembling your dashboard"]`

## Step 6 — Chat hand-off

One message: link to the report file, then one 3–5 sentence second-person
paragraph ("Your net revenue grew N% to $X, driven by… One concern: …"). Stop.

## Edge cases

- **A pillar fails**: finish the other two; show `⚠️ Error — <message>` for it in report and dashboard.
- **No insights**: omit the section and the dashboard callouts.
- **No MRR decomposition**: simple MRR comparison bar.
- **Org < 30 days old**: PP empty; note in header; PP bars at zero.
- **Unequal custom windows**: note once in header and dashboard subtitle.

## Never

Call create/update/delete endpoints, send messages or emails, issue invoices,
credits or refunds, auto-run any recommended action, overwrite a report
silently, or render a dashboard that fetches live data.
