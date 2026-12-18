---
name: arr-snapshot
description: >-
  ARR now, gross vs net, with QoQ and YoY trend and trajectory. Use for "what's our
  ARR", "annual run rate", "ARR growth", "year over year ARR". Not for MRR movement (use
  mrr-growth), NRR (use nrr-check) or the business snapshot (use business-performance).
argument-hint: "[period — e.g. 'this year' or 'last 12 months']"
---

# ARR Snapshot

One call returns net, discount and gross ARR per month for 24 months, enough for the current value, QoQ and YoY.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Gross_ARR_Report` | Read | Fetch |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.

## Fetch

`ZohoBilling_Get_Gross_ARR_Report`, from the first day of the month 23 months ago to the end of the current month (widen `from_date` if the user asks for a longer view):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<YYYY-MM-01, 23 months ago>", "to_date": "<last day of this month>", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```
Read `data.gross_arr_breakdown[]`: per month `date`, `net_arr`, `discount_arr`, `gross_arr`. Current ARR = latest month's `net_arr`; QoQ = vs 3 months earlier; YoY = vs 12 months earlier.

## Output

```
ARR Snapshot — [Month]
─────────────────────────────────────
Net ARR (now):        $X,XXX,XXX
Net ARR (12 mo ago):  $X,XXX,XXX   YoY +XX%
Net ARR (3 mo ago):   $X,XXX,XXX   QoQ +XX%
Gross ARR:            $X,XXX,XXX
Discount gap:         $XX,XXX (X% of gross)
─────────────────────────────────────
Trajectory: 🟢 Accelerating | 🟡 Steady | 🔴 Decelerating
```

- 🟢 Accelerating: YoY > 20% or QoQ growth rate rising
- 🟡 Steady: YoY 5–20%
- 🔴 Decelerating: YoY < 5% or negative

## Constraints

- Report gross and net separately; add ⚠ if the discount gap is > 15% of gross ARR.
- Fewer than 12 months of non-zero ARR: show the run-rate and QoQ only, note "< 12 months history", skip YoY.
- Propose-only: no write actions.
