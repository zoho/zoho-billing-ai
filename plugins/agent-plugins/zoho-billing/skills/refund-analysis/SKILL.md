---
name: refund-analysis
description: >-
  Refunds for a period: total and share of sales, by product and country, spikes
  against the prior period, repeat refunders, out-of-policy automatic refunds and
  likely causes. Works with or without subscriptions. Use for "refund report", "why
  are refunds up", "refund spike", "who keeps getting refunds". Not for one customer's
  payments and credits (use check-customer-account) or why customers left (use
  why-customers-cancel).
argument-hint: "[period, e.g. 'last month' or 'this week']"
---

# Refund Analysis

Shows how much was refunded, where refunds cluster and what changed, for invoice-only and subscription businesses. **Read-only**: it never issues, reverses or changes a refund or a refund policy.

## Tools

| Tool | Read or write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Refund_History_Report` | Read | Fetch 1 |
| `ZohoBilling_Get_Sales_Summary_Report` | Read | Fetch 2 |
| `ZohoBilling_Get_Productwise_Refund_Report` | Read | Fetch 3 |
| `ZohoBilling_Get_Countrywise_Refund_Report` | Read | Fetch 3 |
| `ZohoBilling_Get_Productwise_Revenue_Report` | Read | Fetch 3 |
| `ZohoBilling_Get_Refund_Policy_Details_Report` | Read | Fetch 4 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Setup

**Organization:** ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. `<org>` below is its `organization_id`.
Default period: last 30 days. "Prior period" = the 30 days before it. A named period (this quarter, last month) → the prior period is the same days of the period before (1 Oct–17 Dec → 1 Jul–17 Sep), and every fetch covers both.

## Fetch (in parallel)

1. `ZohoBilling_Get_Refund_History_Report`: every refund, invoice and subscription alike (`refund_history[]`: `date`, `customer_name`, `entity_number`, `refund_mode`, `description`, `bcy_amount`). Read the last 90 days so repeat refunders and the prior period show:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "RefundDate.CustomDate", "from_date": "<today-90d>", "to_date": "<today>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 200}}
```
2. `ZohoBilling_Get_Sales_Summary_Report`: sales billed in the period, for the refund share (`sum_columns.total_sales`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<period start>", "to_date": "<period end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 25, "response_option": 3}}
```
3. `ZohoBilling_Get_Productwise_Refund_Report` (`data.refunds[]`), `ZohoBilling_Get_Countrywise_Refund_Report` (`data.refunds[]`) and `ZohoBilling_Get_Productwise_Revenue_Report` (`data.net_revenue[]`): subscription refunds and revenue, one column per month in `data.headers[]` (the **first** `data.total[]` entry is the overall total, then one per month; check it equals the sum of the months; tested live 2026-12). Run the two refund reports again with `SubscriptionDate.CustomDate` and the prior period's `from_date`/`to_date` for the spike check:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "SubscriptionDate.LastThirtyDays", "group_by": [{"field": "month_start_time", "group": "report"}], "page": 1, "per_page": 200}}
```
4. `ZohoBilling_Get_Refund_Policy_Details_Report`: automatic refunds under the refund policy (`data[]`: `customer_name`, `status`, `amount`, `refundable_amount`, `reason`):
```json
{"query_params": {"organization_id": "<org>", "from_date": "<period start>", "to_date": "<period end>", "page": 1, "per_page": 200}}
```

Paginate while `page_context.has_more_page` is true.

**No subscriptions** (Fetch 3 rows empty while Fetch 1 has refunds): skip BY PRODUCT and BY COUNTRY and say in one line "Product and country splits cover subscription refunds only; showing refunds by customer." Use Fetch 1 for everything else.

## Flags

- Period refunds > 2× the prior 30 days (Fetch 1), and per country > 2× (Fetch 3)
- Product refunds > 10% of that product's revenue (Fetch 3)
- Customer with 3+ refunds in 90 days
- Automatic refund outside the policy (Fetch 4 `status`/`reason` says so, or `amount` > `refundable_amount`)

## Output

`<cur>` is the organization's currency code.

```
Refund Analysis — [Org] · [Period]
Total refunds: <cur> XX,XXX · N refunds · X.X% of sales billed · vs prior period ▲/▼ X%
BY PRODUCT      ⚠ Product B   <cur> X,XXX  N refunds  14.2% of its revenue
BY COUNTRY      ⚠ Germany     <cur> X,XXX  N refunds  2.8× prior period
BY CUSTOMER     Top 5 by amount (name · refunds · amount · mode)
REPEAT REFUNDS  ⚠ Customer X  4 refunds in 90 days · <cur> X,XXX
OUT OF POLICY   N automatic refunds outside the policy — finance review
HYPOTHESES (unconfirmed)
  • Product B spike starts the week of [date] — possible product or billing issue
```

## Constraints

- Label hypotheses as hypotheses; base them on patterns (timing, product, mode, description text), never invent causes.
- Zero refunds: "No refunds in this period 🟢". No policy data: skip OUT OF POLICY with a one-line note. No sales billed: skip the share.
- Read-only: no refunds issued or reversed, no policy changes, no customer contact.
