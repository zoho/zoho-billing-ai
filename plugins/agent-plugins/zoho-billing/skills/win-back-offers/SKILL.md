---
name: win-back-offers
description: >-
  One win-back offer (discount, pause, downgrade, follow-up or accept) per
  subscription cancelling or cancelled in the last 7 days, by reason, lifetime value
  and tenure. Propose-only. Use for "run retention", "retention offers", "what to
  offer cancelling customers", "who should I win back". Not for why customers left
  (use why-customers-cancel), revenue at risk (use save-at-risk-customers) or making
  the change (use manage-subscriptions).
argument-hint: "[organization] [pre-churn | win-back | both] [days ahead, default 30]"
---

# Win-back Offers

Propose-only: shows one offer per subscription for a person to approve. Never applies coupons, pauses, downgrades, cancels, reactivates or emails; approved offers are done in Zoho Billing by a person.

Two cohorts, both by default:
- **Pre-churn**: active subscriptions scheduled to cancel in the next 30 days (or the days the user names). Save rates are highest here.
- **Win-back**: subscriptions cancelled in the last 7 days. Never widen a window without asking.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Non-Renewing_Subscriptions_Report` | Read | 2 (pre-churn) |
| `ZohoBilling_Get_Churned_Subscriptions_Report` | Read | 2 (win-back) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Workflow

### 1. Organization and matrix

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): named organization, else `is_default_org: true`. State name and `mode` in one line; keep `currency_code`. Lookup fails → report, stop.

Read `config/retention-matrix.yaml` ([../../config/retention-matrix.yaml](../../config/retention-matrix.yaml)) once: `currency`, `ltv_tiers`, `ltv_tiers_by_currency`, `ltd_tiers`, `reason_taxonomy`, `pre_churn_matrix`, `win_back_matrix`. Never hardcode its values. If it is missing or does not parse, stop and say so. If `ltv_tiers_by_currency` has an entry for the organization's `currency_code`, use it as the LTV tiers and say so in one line. Otherwise amounts are in the file's `currency`: if that differs from the organization's `currency_code`, say once "The LTV tiers are set in <currency> but <org> bills in <currency_code>; tell me the amounts to use, or I'll apply them as numbers in <currency_code>." Amounts the user gives in the request or in their standing instructions (CLAUDE.md, a Claude Project's instructions), for example "high value above ₹4,00,000", replace the file's; say which you used.

### 2. Cohorts (side by side; reports carry reason, LTV and tenure, no other call needed)

Pre-churn, `ZohoBilling_Get_Non-Renewing_Subscriptions_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "ScheduledCancelDate.CustomDate", "from_date": "<today>", "to_date": "<today + days>", "sort_column": "next_invoice_date", "sort_order": "A", "page": 1, "per_page": 100, "response_option": 1}}
```
Win-back, `ZohoBilling_Get_Churned_Subscriptions_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "CancelledDate.CustomDate", "from_date": "<today − 7>", "to_date": "<today>", "select_columns": [{"field": "subscription_number", "group": "subscriptions"}, {"field": "customer_name", "group": "subscriptions"}, {"field": "plan_name", "group": "subscriptions"}, {"field": "amount", "group": "subscriptions"}, {"field": "cancellation_reason", "group": "subscriptions"}, {"field": "ltv", "group": "subscriptions"}, {"field": "ltd", "group": "subscriptions"}], "page": 1, "per_page": 100, "response_option": 1}}
```
Rows in `subscriptions[]`; next page only while `page_context.has_more_page` is `true`. Keep per row: `subscription_id`, `subscription_number`, `customer_name`, `plan_name`, `amount`, `cancellation_reason`, `ltv`, `ltd`, and the date (`next_invoice_date` for pre-churn). A subscription in both cohorts counts once, as win-back.

- `mrr`: `amount`, divided by 12 or 3 when `plan_name` shows a yearly or quarterly cycle; if the cycle is unclear keep `amount` and mark it unverified.
- `ltv`, `ltd` arrive as strings: use them as numbers; missing → 0 and note it.

Both cohorts empty → "No subscriptions are scheduled to cancel in the next <days> days or cancelled in the last 7 days." If the organization has no subscriptions at all, say offers apply to subscriptions only. Stop.

### 3. Classify the reason

Lowercase `cancellation_reason`; the first `reason_taxonomy` bucket (in file order) with a keyword contained in it wins; empty or no match → `unknown`. Note the matched keyword.

If more than 10% are `unknown`, list up to 10 of those reasons and propose keywords to add to `reason_taxonomy`. Only if reasons are too varied for keywords, classify them yourself and mark them "judged". Non-English reasons usually end up `unknown`: suggest localized keywords.

### 4. Pick the offer

- **LTV tier**: first entry in `ltv_tiers` where `ltv` ≥ `min` (if set) and `ltv` < `max` (if set). **Tenure tier**: same with `ltd_tiers` `min_days` / `max_days`.
- Walk `pre_churn_matrix` (pre-churn) or `win_back_matrix` (win-back) top to bottom. A rule's `match` is an AND of `reason`, `ltv` (tier), `ltd` (tier); an omitted field means any; `match: {}` is the catch-all. The first matching rule wins: take its `action`, `params`, `rationale` and its position (rule #, from 1).
- No rule matched → `human_triage` and flag "matrix has no catch-all rule".
- Actions: `discount`, `pause`, `downgrade`, `human_triage`, `standard_offer`, `accept`; flag any other name.

### 5. Show the proposals

```
Retention offers · <organization> (<mode>) · <today> · propose-only, nothing changed
Pre-churn: <n> subscriptions · <currency> <mrr> MRR at risk
Win-back: <n> subscriptions · <currency> <mrr> MRR lost
Offers: discount <a> · pause <b> · downgrade <c> · human_triage <d> · standard_offer <e> · accept <f>
```

Then per cohort, grouped by action, soonest date first, one numbered block per subscription:

```
1. <customer> · <subscription_number> · <plan> · MRR <mrr> · cancels <date>
   Reason "<cancellation_reason>" → <bucket> · LTV <ltv> (<tier>) · <ltd> days (<tier>)
   Offer: <action + params> · rule #<n>: <rationale>
```

Past 25 rows per cohort, show the 25 largest by MRR and the rest as counts per action. End with notes: unknown-reason rate, catch-all hits, rows with missing LTV/tenure or unverified MRR (if every LTV is 0, the data is likely missing, not the matrix wrong).

### 6. Approve

Ask the user to approve, change or reject each offer (`Approve all` · `Choose` · `Not now`), then list the approved ones as a checklist for a person to carry out in Zoho Billing. Do not execute any of them. To tune offers, edit `config/retention-matrix.yaml`.

## Rules

- Only Zoho Billing data from this conversation; a failed call → say so, skip that cohort.
- Show name, plan and value only; no emails or payment details.
- Do not add amounts in different currencies.

## Known limits

Tested live: the pre-churn call (rows with `subscription_id`, reason, `ltv`, `ltd`) and the win-back call with these `select_columns`. The matrix walk is applied by Claude from the YAML; no script is needed.
