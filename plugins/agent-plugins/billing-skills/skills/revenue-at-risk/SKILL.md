---
name: revenue-at-risk
description: >-
  Subscriptions that will hit revenue in the next X days - under risk (failing payment),
  card expiring before renewal, scheduled cancellation, fixed term ending - with amount,
  date and next step. Use for "revenue at risk in 30 days", "who am I about to lose",
  "under risk subscriptions". Not for one failed payment (use
  payment-failure-diagnosis), lost signups (use recovery-agent) or unpaid invoices (use
  collections-agent).
argument-hint: "[organization] [days: 7 | 14 | 30 | 60 | 90, default 30]"
---

# Revenue at Risk

Reads only. Step 5 creates card-update links, and only after approval; this skill never charges, cancels, changes or emails.

`X` = days ahead (default 30, max 90). `end` = today + X.

For "how do I stop losing customers to …" questions with no data needed, answer from [retention-playbook.md](references/retention-playbook.md) and offer to check the user's numbers. Do not read it during a normal run.

## Tools

| Tool | Read/Write | Cause |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Subscriptions_Dunning_Report` | Read | 1. Under risk (payment failing) |
| `ZohoBilling_Get_Card_Expiry_Report` | Read | 2. Card expires before renewal |
| `ZohoBilling_Get_Non-Renewing_Subscriptions_Report` | Read | 3. Scheduled to cancel |
| `ZohoBilling_Get_Subscription_Expiry_Report` | Read | 4. Fixed term ending |
| `ZohoBilling_Create_a_Hosted_Page_to_Update_Card` | **Write** (link only, no money moves) | Step 5, after approval |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Workflow

### 1. Organization

Call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an ID; use the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `mode`, `currency_code`. Say in one line which one (and that it is live, if so). If the call fails, report it and stop.

### 2. Count each cause (side by side)

Every call: `{"query_params": {"organization_id": "<id>", "page": 1, "per_page": 25, "response_option": 3, ...}}`. Keep `page_context.total` and the amount in `page_context.sum_columns`.

| Cause | Tool | Extra `query_params` |
|---|---|---|
| 1 | Dunning | `"filter_by": "RetryDate.CustomDate", "from_date": "<today − 30>", "to_date": "<end>"` |
| 2 | Card expiry | `"filter_by": "Expired.LastMonth"`, `"Expiring.ThisMonth"`, `"Expiring.NextMonth"`, then `"Expiring.CustomMonth"` + `"custom_date": "YYYY-MM"` for each later month up to `end` (one call each) |
| 3 | Non-renewing | `"filter_by": "ScheduledCancelDate.CustomDate", "from_date": "<today>", "to_date": "<end>"` |
| 4 | Subscription expiry | `"filter_by": "ExpiryDate.CustomDate", "from_date": "<today>", "to_date": "<end>"` |

If all counts are 0, say "Nothing affects revenue in the next X days." and stop.

### 3. Rows, only where the count is above 0

Same call with `"response_option": 0` and the sort below; one page only (if more than 25, say so). Keep only:

| Cause | Rows in | Sort | Keep |
|---|---|---|---|
| 1 | `subscriptions` | `bcy_amount` D | `subscription_id`, `subscription_number`, `customer_name`, `gateway_error_message`, `next_retry_at`, `bcy_amount`, `ltv` |
| 2 | `card_expiry_reports` | `amount` D | `subscription_id` (if present), `subscription_number`, `customer_name`, `last_four_digits`, `expiry_month`, `expiry_year`, `next_renewal_date`, `amount` |
| 3 | `subscriptions` | `next_invoice_date` A | `subscription_number`, `customer_name`, `plan_name`, `amount`, `cancellation_reason`, `next_invoice_date`, `ltv` |
| 4 | `subscriptions` | `expires_at` A | `subscription_number`, `customer_name`, `plan_name`, `amount`, `expires_at` |

Cause 2: keep a card only if `next_renewal_date` ≤ `end` and the card expires before that date — that renewal will fail. If a subscription appears under several causes, list it once, under the earliest cause number.

### 4. Show it

> **<organization>: <currency> <total> at risk in the next X days · <N> subscriptions**
> 1. Under risk (payment failing): <n> · <amount>
> 2. Card expires before renewal: <n> · <amount>
> 3. Scheduled to cancel: <n> · <amount>
> 4. Fixed term ending: <n> · <amount>

Then one line of why: the top `gateway_error_message` (cause 1) and the top `cancellation_reason` (cause 3) with counts; name the 3 highest-`ltv` customers.

Then one list, soonest date first (lost on: `next_retry_at`, `next_renewal_date`, `next_invoice_date`, `expires_at`), at most 15 rows:

| # | Customer | Amount | Lost on | Next step |
|---|---|---|---|---|

| Cause | Next step |
|---|---|
| 1, card error (expired, declined, invalid) | Card-update link |
| 1, insufficient funds / temporary | Wait for the retry; link if it fails again |
| 2 | Card-update link before renewal |
| 3 | Call before the date; address their reason |
| 4 | Offer a renewal or new term before it ends |

For a full plan on one cause, name the agent: 1 → `dunning-agent`, 2 → `payment-intelligence-agent`, 3 → `retention-agent`.

### 5. Card-update links (after approval)

Ask: "Create card-update links for the rows marked **Card-update link**?" (`Create all` · `Choose` · `Not now`). On yes, one call per subscription:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "body": {"subscription_id": "<subscription ID>"}}
```

Use the row's `subscription_id` (fetch it with the row; never guess an ID). List each link as `1. Customer → <link>` and say "Send each link to the customer; this skill does not email." On a failure, stop and report.

### 6. Prevent it (only tips whose finding is true, max 3)

| Finding | Tip |
|---|---|
| Cause 1 > 0 | Dunning retries and emails, if not on yet: Settings → Subscriptions → Dunning Management |
| Cause 2 > 0 | "Card about to expire" email: Settings → Customization → Email Notifications |
| Cause 3 has price or temporary reasons | Offer a pause: Settings → Subscriptions → General → Pause and Resume |
| Cause 4 > 0 | Auto-renew fixed-term plans, or remind before the end date |

## Rules

- Only Zoho Billing data from this conversation; if a call fails, say so and skip that cause.
- Tables of at most 5 short columns; long text as numbered lines. Card: last four digits only.
- Do not add amounts in different currencies.

## Known limits

Tested live (counts and rows): all four reports with `CustomDate` windows. Not tested on real rows: causes 1, 2 and 4 (the test organizations had none) and the card-update link write.
