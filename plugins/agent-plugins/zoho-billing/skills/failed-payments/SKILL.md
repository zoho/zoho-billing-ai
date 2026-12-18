---
name: failed-payments
description: >-
  Failed subscription payments: who is failing now, ranked P0-P3 with an action each,
  and failures over any period by error code and gateway, with prevention.
  Propose-only. Use for "dunning report", "which payments are failing", "most common
  error codes", "failures by gateway over 6 months". Not for expiring cards or revenue
  at risk (use save-at-risk-customers) or one customer's failure (use
  check-customer-account).
argument-hint: "[organization] [dunning | patterns] [this-month | last-30-days | from to]"
---

# Failed Payments

Two views of subscription renewals that fail to charge: **A. Failing now** (the dunning cohort, ranked with an action each) and **B. Failure patterns** (types, gateways, trend, prevention from `config/decision-matrix.yaml`). Run both unless the user asks for one: "dunning", "who to act on" → A; "why", "by gateway", "trend", "prevent" → B.

Propose-only: never retries a payment, emails, changes a card, subscription or setting. Every action is for a person to approve and do in Zoho Billing.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Get_Subscriptions_Dunning_Report` | Read | A |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | B |
| `ZohoBilling_Get_Payment_Failures_Summary_Report` | Read | B |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## 1. Organization and period

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `mode`, `currency_code`; say in one line which one. Lookup fails → report, stop.

Periods: A uses `RetryDate.ThisMonth` unless the user names another `RetryDate.*` value (`Today`, `ThisWeek`, `ThisQuarter`, `PreviousMonth`, …) or `RetryDate.CustomDate` with `from_date`/`to_date`. B uses the last 30 days unless named.

## A. Failing now (dunning)

`ZohoBilling_Get_Subscriptions_Dunning_Report`:

```json
{"query_params": {"organization_id": "<org>", "filter_by": "RetryDate.ThisMonth", "page": 1, "per_page": 200, "sort_column": "bcy_amount", "sort_order": "D", "response_option": 1}}
```

Rows in `subscriptions[]`: `subscription_number`, `customer_name`, `email`, `plan_name`, `bcy_amount`, `ltv`, `ltd` (days), `retry_number`, `next_retry_at`, `gateway_error_code`, `gateway_error_message`, `invoice_number`. Totals come from the report, never add them up: `page_context.total` = subscriptions in dunning, `page_context.sum_columns.subscriptions.bcy_amount` = amount at risk. Fetch the next page only while `page_context.has_more_page` is `true`. Empty → "No subscriptions in dunning for <period>."; skip to B.

Normalise: error code lowercased, empty → `unknown`; empty message → "No error message returned"; missing numbers → 0.

**Score** each subscription: each component = value ÷ cohort max × 100 (0 if the max is 0); composite = 0.35 amount (`bcy_amount`) + 0.30 `ltv` + 0.20 lifetime (`ltd`) + 0.15 `retry_number`, one decimal. **High-value** = `ltv` ≥ 5000 or `ltd` ≥ 365.

**Tier** (first match): **P0** (act in 24 h) composite ≥ 75, or `retry_number` ≥ 3 and high-value · **P1** (48 h) ≥ 50 · **P2** (5 business days) ≥ 25 · **P3** monitor.

**Action**: read [error-code-playbooks.md](references/error-code-playbooks.md) and apply it per subscription.

Show:

1. **Summary**: subscriptions in dunning · amount at risk · P0/P1/P2/P3 · high-value at risk · needs escalation · auto-recoverable (count, amount) · dominant error code (%). Then 2-3 sentences on the strongest signal.
2. **By error code** (amount desc, totals row): `Error code | Subs | Amount | P0 | Action`; owner, averages and auto-recovery are in item 4.
3. **Action list** (P0 → P3, then score desc; past 25 rows, show P0-P1 and offer the rest): `# | Customer | Amount | Tier | Action`, with notes ★ ⚠ ↻ and the retry date as a numbered line below when needed.
4. **Playbooks in play**: one numbered line per error code present: root cause · owner · primary → secondary · retry delay · escalate at retry · customer message · auto-recovers (yes/no) · avg LTV · avg lifetime (`ltd`) of its subscriptions.
5. **Next steps**: Today (P0) · within 48 h (P1) · within 5 business days (P2) · monitor (P3, count only unless ≤ 5).

Footer: "Score = 35% amount · 30% LTV · 20% lifetime · 15% retries." For card errors, card-update links are created by **save-at-risk-customers** after approval.

## B. Failure patterns and prevention

Side by side. Failures, `ZohoBilling_Get_Payment_Failures_Report` (rows in `payments[]`; `page_context.total` = failures; next page only while `has_more_page`):

```json
{"query_params": {"organization_id": "<org>", "from_date": "<from>", "to_date": "<to>", "page": 1, "per_page": 200, "response_option": 1, "show_all_transactions": true}}
```

`show_all_transactions: true` returns **every retry**; without it Zoho returns only the latest failed attempt per subscription (tested live 2026-12). Count each failed invoice once: group rows by `invoice_number` (else subscription), keep the latest attempt, and sum `bcy_amount` over those; say how many retries were folded in. Per row use customer, subscription, amount (`bcy_amount`), gateway (`gateway_name`) and error (`gateway_error_code`, message); if names differ, use what the reply gives.

Trend, `ZohoBilling_Get_Payment_Failures_Summary_Report` from the start of the prior period of equal length to `<to>` (`data.failures[]`: `date`, `total`; add up `total` yourself, because `data.total_count` can come back as "0.00"):

```json
{"query_params": {"organization_id": "<org>", "from_date": "<prior_from>", "to_date": "<to>", "group_by": "daily"}}
```

Use `"group_by": "monthly"` when the span exceeds 92 days. Compare failures in the period with the prior period.

Read `config/decision-matrix.yaml` ([../../config/decision-matrix.yaml](../../config/decision-matrix.yaml)), section `prevention_matrix.failure_patterns`, and `prevention_matrix.actions`; never hardcode its values (the `card_expiry` section belongs to save-at-risk-customers).

- **Failure type** = first `classification` entry with a keyword in the lowercased error code or message, else `unknown`.
- Per type and per gateway: failures, unique customers, amount, top 3 messages. **Systemic** = share ≥ `systemic_min_share_pct` or customers ≥ `systemic_min_customers`. **Trend**: increasing / decreasing beyond `trend_change_pct`, else stable.
- Systemic or increasing types get `failure_patterns.actions.<type>` with its `description` and `urgency` from `actions`; stable, non-systemic types are listed with no action.

Show: failures in the period with the trend; `Type | Failures | Customers | Amount | Systemic`; `Gateway | Failures | Customers | Amount | Share`; then prevention actions as numbered lines (action, why: share, customers, trend). Empty → "No payment failures between <from> and <to>."

## Make it automatic

End with one line unless the user already declined it this session: "Want this every morning without asking? **automate-tasks** can email you subscriptions that newly failed payment, highest amount first on a schedule. Nothing is created until you approve it." On yes, pass automate-tasks the need in one sentence (what, threshold, timing, who gets the email).

## Rules

- Only Zoho Billing data from this conversation; a failed call → say so, skip that part.
- No subscriptions at all (both views empty and the organization bills invoices only): say failed payments here are subscription renewals and suggest **chase-overdue-invoices** for unpaid invoices.
- Tables of at most 5 short columns; long text as numbered lines. Never show card numbers.
- Reuse fetched rows for follow-ups; do not repeat calls.

## Known limits

Tested live: all three reports return valid empty replies on the test organizations (no dunning or failures there), so scoring, the row field names of the failures report and the gateway split are untested on real rows.
