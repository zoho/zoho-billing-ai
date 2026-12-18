---
name: refund-analysis
description: >-
  Refunds by product and country, spikes vs the prior period, repeat refunders,
  out-of-policy refunds and likely causes. Use for "refund report", "why are refunds
  up", "refund spike". Not for one customer's credits and payments (use
  invoice-investigator) or why customers left (use churn-classifier).
argument-hint: "[period — e.g. 'last month' or 'this week']"
---

# Refund Digest

Notify-only.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Refund_History_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Productwise_Refund_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Countrywise_Refund_Report` | Read | Fetch 3 |
| `ZohoBilling_Get_Refund_Policy_Details_Report` | Read | Fetch 4 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
Default period: last 30 days.

## Fetch (in parallel)

1. `Get_Refund_History_Report` (`refund_history[]`); use the last 90 days so repeat refunders show:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "RefundDate.CustomDate", "from_date": "<today-90d>", "to_date": "<today>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
2. `Get_Productwise_Refund_Report` and 3. `Get_Countrywise_Refund_Report` (`data.refunds[]`, `data.total[]`, one column per month in `data.headers[]`: sum them); run each again with `SubscriptionDate.CustomDate` and the prior 30 days' `from_date`/`to_date` for the spike check:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastThirtyDays", "group_by": [{"field": "month_start_time", "group": "report"}], "page": 1, "per_page": 200}}
```
4. `Get_Refund_Policy_Details_Report` (automatic refunds, `data[]`: `status`, `refundable_amount`, `reason`):
```json
{"query_params": {"organization_id": "<org>", "from_date": "<today-30d>", "to_date": "<today>", "page": 1, "per_page": 200}}
```

Paginate while `page_context.has_more_page` is true.

## Flags

- Product refunds > 10% of that product's revenue
- Country refunds > 2× the prior period
- Customer with 3+ refunds in 90 days
- Refund after the policy window

## Output

```
Refund Digest — [Period]
Total refunds: $XX,XXX · N transactions · X.X% of revenue
BY PRODUCT      ⚠ Product B   $X,XXX  N refunds  14.2% of revenue
BY COUNTRY      ⚠ Germany     $X,XXX  N refunds  2.8× prior period
REPEAT REFUNDS  ⚠ Customer X  4 refunds · $X,XXX
OUT OF POLICY   N refunds after the policy window — finance review
HYPOTHESES (unconfirmed)
  • Product B spike coincides with [event] — possible feature issue
```

## Constraints

- Label hypotheses as hypotheses; describe patterns, no amounts in them.
- Zero refunds: "No refunds in this period 🟢". No policy data: skip the out-of-policy line with a note.
- Propose-only: no refunds issued, no policy changes.
