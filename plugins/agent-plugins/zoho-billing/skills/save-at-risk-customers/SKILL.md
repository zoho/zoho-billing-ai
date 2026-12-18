---
name: save-at-risk-customers
description: >-
  Subscription revenue at risk within X days: failing payments, cards expiring before
  renewal, scheduled cancellations, fixed terms ending, checkout drop-outs, a next
  step each, card-update links and a win-back plan for abandoned carts after approval.
  Use for "who am I about to lose", "revenue at risk", "cards expiring", "abandoned
  carts". Not for failed-payment plans (use failed-payments) or offers (use
  win-back-offers).
argument-hint: "[organization] [days: 7 | 14 | 30 | 60 | 90, default 30] [recovery]"
---

# Revenue at Risk

Reads only. Step 5 creates card-update links, and only after approval; this skill never charges, cancels, changes or emails.

## Tools

| Tool | Read/Write | Cause |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | Setup |
| `ZohoBilling_Get_Subscriptions_Dunning_Report` | Read | 1. Payment failing now |
| `ZohoBilling_Get_Card_Expiry_Report` | Read | 2. Card expires before renewal |
| `ZohoBilling_Get_Non-Renewing_Subscriptions_Report` | Read | 3. Scheduled to cancel |
| `ZohoBilling_Get_Subscription_Expiry_Report` | Read | 4. Fixed term ending |
| `ZohoBilling_Get_Lost_Opportunities_Report`, `ZohoBilling_Get_Abandoned_Carts_Report` | Read | 5. Checkout drop-outs (last 14 days) |
| `ZohoBilling_List_all_Subscriptions` | Read | Only if every count is 0 |
| `ZohoBilling_Create_a_Hosted_Page_to_Update_Card` | **Write, after approval** (link only, no money moves) | Step 5 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

## Workflow

`X` = days ahead (7, 14, 30, 60 or 90; default 30). `end` = today + X.

For a general question ("how do I stop losing customers to failed payments?", "what offer works for price complaints?"), answer from [retention-playbook.md](references/retention-playbook.md) without calling Zoho Billing, then offer to check the user's numbers. Read it only for such questions.

### 1. Organization

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `mode`, `currency_code`; say in one line which one (and that it is live, if so). If the lookup fails, report it and stop.

### 2. Count each cause (side by side)

One cause asked for ("which cards are expiring", "who is scheduled to cancel", "abandoned carts") → call only that cause's rows and show only its lines; the full headline is for "revenue at risk" or "who am I about to lose".

Every call: `{"query_params": {"organization_id": "<id>", "page": 1, "per_page": 25, "response_option": 3, ...}}`. Keep `page_context.total` and the amount in `page_context.sum_columns`.

| Cause | Tool | Extra `query_params` |
|---|---|---|
| 1 | Dunning | `"filter_by": "RetryDate.CustomDate", "from_date": "<today − 30>", "to_date": "<end>"` |
| 2 | Card expiry | `"filter_by": "Expired.LastMonth"`, `"Expiring.ThisMonth"`, `"Expiring.NextMonth"`, then `"Expiring.CustomMonth"` + `"custom_date": "YYYY-MM"` for each later month up to `end` (one call each) |
| 3 | Non-renewing | `"filter_by": "ScheduledCancelDate.CustomDate", "from_date": "<today>", "to_date": "<end>"` |
| 4 | Subscription expiry | `"filter_by": "ExpiryDate.CustomDate", "from_date": "<today>", "to_date": "<end>"` |
| 5a | Lost opportunities | `"from_date": "<today − 14>", "to_date": "<today>"`; keep `page` and `per_page` |
| 5b | Abandoned carts | same dates as 5a |

5a still requires `page` and `per_page` (the call fails without them) but ignores them and `response_option`, and always returns its full list in `payments` (up to 2,000 rows, no count): its count is the length of `payments`, and those rows are its Step 3 data, so do not call it again. If 5b fails with "Abandoned cart tracking is disabled", note it for Step 6 and continue.

If every count is 0, check `ZohoBilling_List_all_Subscriptions` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<id>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "response_option": 3}}`. If `page_context.total` is 0, say this check is for subscription businesses and suggest **chase-overdue-invoices** for unpaid invoices; stop. Otherwise say "Nothing affects revenue in the next X days." and show only the Step 6 tips that apply.

### 3. Rows, only where the count is above 0

Same call with `"response_option": 0` and the sort below; one page only (if more than 25, say so and show the 25 largest). Keep only:

| Cause | Rows in | Sort | Keep |
|---|---|---|---|
| 1 | `subscriptions` | `bcy_amount` D | `subscription_id` (if present), `subscription_number`, `customer_name`, `gateway_error_message`, `next_retry_at`, `bcy_amount`, `ltv` |
| 2 | `card_expiry_reports[0].cards[]` (tested live 2026-12) | `amount` D | `subscription_id` (if present), `subscription_number`, `customer_name`, `last_four_digits`, `expiry_month`, `expiry_year`, `next_renewal_date`, `amount` |
| 3 | `subscriptions` | `next_invoice_date` A | `subscription_id`, `subscription_number`, `customer_name`, `plan_name`, `amount`, `cancellation_reason`, `next_invoice_date`, `ltv` |
| 4 | `subscriptions` | `expires_at` A | `subscription_number`, `customer_name`, `plan_name`, `amount`, `expires_at` |
| 5a | `payments` | — | customer, email, amount, error reason (names as the reply gives them) |
| 5b | `abandoned_carts` or the list in the reply | — | `email`, `plan_name`, `cart_value`, `created_time` |

Cause 2: expiry date = last day of `expiry_month`/`expiry_year`. Put each card in one segment of `config/decision-matrix.yaml` → `prevention_matrix.card_expiry`, and use that segment's `action`:
- `expired`: from `Expired.LastMonth` (update payment method). Zoho returns **every** expired card, not only last month's (tested live 2026-12): keep cards whose subscription renews inside the window (`next_renewal_date` from today to `end`). Cards renewing after `end` → one line "<N> more expired cards renew after <end> (<currency> <sum>): fix them too", not in the total; older expiries with no upcoming renewal → one count line, not as risk. A run that counted every future renewal reported USD 12.16M for 30 days where only USD 2.45M renewed in the window (tested live 2026-12).
- `fails_at_renewal`: `next_renewal_date` ≤ `end` and after the expiry date — that renewal will fail (card-update link).
- `expiring`: expires this or next month but renews before the expiry date. Not at risk yet: not in the total, shown as one line (remind the customer).

`expired` and `fails_at_renewal` are cause 2. Mark a cause-2 card **high value** when `amount` ≥ the organization's currency entry in `prevention_matrix.high_value_amount_by_currency` (none → `high_value_amount`, as USD, and say so): its next step adds `personal_outreach` (the account owner contacts the customer). If the config file is missing, use the actions above and skip the high-value mark. A subscription under several causes is listed once, under its earliest cause number.

### 4. Show it

> **<organization>: <currency> <total> at risk in the next X days · <N> subscriptions**
> 1. Payment failing now: <n> · <amount>
> 2. Card expires before renewal: <n> · <amount>
> 3. Scheduled to cancel: <n> · <amount>
> 4. Fixed term ending: <n> · <amount>
> Lost at checkout, last 14 days (not in the total): <n> payment errors · <n> abandoned carts
> Cards expiring soon, renewal still safe (not in the total): <n> · <amount>: remind them to update

Then one line of why: the top `gateway_error_message` (cause 1) and the top `cancellation_reason` (cause 3) with counts ("most" only for more than half); name the 3 highest-`ltv` customers.

Then one list for causes 1-4, soonest loss first (lost on: `next_retry_at`, `next_renewal_date`, `next_invoice_date`, `expires_at`), then largest amount, at most 15 rows, and checkout drop-outs as numbered lines below it:

| # | Customer | Amount | Lost on | Next step |
|---|---|---|---|---|

| Cause | Next step |
|---|---|
| 1, card error (expired, declined, invalid) | Card-update link |
| 1, insufficient funds / temporary | Wait for the retry; link if it fails again |
| 2, expired or fails at renewal | Card-update link before renewal; high value: the account owner also calls |
| 3 | Call before the date; address their reason |
| 4 | Offer a renewal or new term before it ends |
| 5 | Email them to try again; they already chose a plan |

For the full ranked plan of cause 1 use **failed-payments**; for an offer per cause-3 subscription use **win-back-offers**; for a recovery action per cause-5 lead or cart, see Step 5b.

### 5. Card-update links (after approval)

If `mode` is live, say first: "<organization> is live: these links are for real customers." Ask: "Create card-update links for the rows marked **Card-update link**?" (`Create all` · `Choose` · `Not now`; in Claude Code use `AskUserQuestion`). Only on yes, read [card-update-links.md](references/card-update-links.md) and follow it with `ZohoBilling_Create_a_Hosted_Page_to_Update_Card`.

### 5b. Win back checkout drop-outs (on request)

If cause 5 has rows, offer: "Want a recovery action for each lost signup and abandoned cart?" If the user asks only about abandoned carts or lost signups ("run recovery", "who didn't finish signing up"), skip causes 1-4 after Step 1 and go straight here. Read [signup-recovery.md](references/signup-recovery.md) and follow it; it uses `config/recovery-matrix.yaml` and is propose-only.

### 6. Prevent it (only tips whose finding is true, max 3)

Write "if it isn't on yet": a setting may already be on.

| Finding | Tip |
|---|---|
| Cause 1 > 0 | Dunning retries and emails: Settings → Subscriptions → Dunning Management |
| Cause 2 or expiring cards > 0 | "Card about to Expire" email: Settings → Customization → Email Notifications |
| Cause 3 has price or temporary reasons | Offer a pause: Settings → Subscriptions → General → Pause and Resume |
| Cause 4 > 0 | Auto-renew fixed-term plans, or remind before the end date |
| Abandoned cart tracking off | Settings → Hosted Payment Pages → More → Enable Tracking |
| India and cause 1 card failures > 0 | UPI AutoPay (Zoho Payments or Razorpay) often fails less than cards |

## Make it automatic

End with one line unless the user already declined it this session: "Want this every Monday without asking? **automate-tasks** can email you cards expiring before their renewal and cancellations scheduled in the next 30 days on a schedule. Nothing is created until you approve it." On yes, pass automate-tasks the need in one sentence (what, threshold, timing, who gets the email).

## Rules

- Only Zoho Billing data from this conversation; if a call fails, say so and skip that cause.
- Count first, fetch rows once per cause, reuse them for follow-ups.
- Tables of at most 5 short columns; long text (emails, links, reasons) as numbered lines. Cards: last four digits only.
- Do not add amounts in different currencies.

## Known limits

Tested live (counts and rows): all four risk reports with `CustomDate` / `CustomMonth` windows, lost opportunities, abandoned-carts counts. Not tested on real rows: causes 1, 2, 4 and abandoned carts (the test organizations had none), and the card-update link write. Lost opportunities and abandoned carts need hosted checkout pages to have data.
