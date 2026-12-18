---
name: renewals-this-week
description: >-
  Subscriptions renewing in the next 14 (or N) days, ranked by amount, with one motion
  each (hold price, pitch annual, upgrade, save-call). Use for "upcoming renewals",
  "what's renewing soon". Not for revenue at risk (use revenue-at-risk), retention
  offers (use retention-agent) or upsell (use expansion-opportunities).
argument-hint: "[days — e.g. '30' for 30-day window, default is 14]"
---

# Renewals This Week

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Upcoming_Renewal_Details_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_LTV_Report` | Read | Fetch 2 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Setup

**Organization:** call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
Window: next 14 days; if `$ARGUMENTS` is a number, that many days.

## Fetch (in parallel)

1. `Get_Upcoming_Renewal_Details_Report` (`upcoming_renewal_details[].subscriptions[]`: `renewal_date`, `upcoming_renewal_amount`, `plan_name`, `status`, `payment_mode`). `SubscriptionDate.NextSevenDays` / `NextThirtyDays` also work:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<today>", "to_date": "<today+N>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
2. `Get_LTV_Report` (org-level `data.ltv[]`; no per-customer LTV, so compare each renewal's annualised amount against it):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.ThisMonth", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```

Paginate while `page_context.has_more_page` is true.

## Motion (first match wins)

| Condition | Motion |
|---|---|
| `status` past due / unpaid, or a recent payment failure | 📞 **Save-call** — human outreach before renewal (show last payment date and failure reason if known) |
| Annualised amount well above org LTV | 📅 **Hold price** — don't risk it |
| Monthly plan, tenure > 6 months, no payment issues | 📆 **Pitch annual** — discount for annual |
| Usage near plan limit or repeated add-on buys | ⬆ **Pitch upgrade** |
| Otherwise | 📅 **Hold price** |

## Output

```
Renewals — Next [N] Days    [date]
Total renewal amount: $XXX,XXX · N subscriptions
 #  Customer      Plan            Amount   Renews   Motion
 1  Acme Corp     Enterprise      $4,200   Jul 1    📅 Hold price
 2  At-Risk Co    Professional    $1,200   Jul 4    📞 Save-call
By motion: Hold N · Pitch annual N · Pitch upgrade N · Save-call N
```

## Constraints

- Only renewals inside the window. Zero: "No renewals in the next [N] days".
- LTV unavailable: default to Hold price and say "LTV data unavailable — using conservative motion".
- Propose-only: no subscription changes, no quotes created.
