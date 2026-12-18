---
name: follow-up-quotes
description: >-
  Work the Zoho Billing quote pipeline: win rate, waiting quotes ranked with a next
  move, win rate by discount band, and follow-up emails after approval. Use for "which
  quotes are pending", "follow up on my quotes", "quote win rate", "what discount wins
  deals". Not for unpaid invoices (use chase-overdue-invoices), creating a quote (use
  new-sale) or overall revenue (use business-performance).
argument-hint: "[organization] [customer name] [last-90-days | last-6-months]"
---

# Follow Up Quotes

Every quote left waiting is a subscription or sale that has not started; nothing in Zoho Billing follows them up on its own.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` or `ZohoBilling_List_all_Organizations` | Read | Step 1 |
| `ZohoBilling_List_all_Quotes` | Read | Steps 2 and 3 |
| `ZohoBilling_List_all_Comments_of_a_Quote` | Read | Step 4: when the quote was last emailed, and whether an email bounced |
| `ZohoBilling_Get_Email_Content_of_a_Quote` | Read | Step 4: recipient and the quote's link |
| `ZohoBilling_Get_a_Quote` | Read | Discount analysis |
| `ZohoBilling_Get_Sales_by_Customer_Report` | Read | Discount analysis (customer value) |
| `ZohoBilling_Email_a_Quote` | **Write, after approval** (sends email) | Step 5 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

Every call after Step 1 includes `"headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" }`.

- `"response_option": 3` returns only `page_context.total` (count) and `page_context.sum_columns.total` (value), no rows. Use it for every number.
- `status`, `estimate_type`, `date_start`, `date_end` and `customer_name` combine; never add `filter_by` to the same call. Check that `page_context.search_criteria` lists each condition; if one is missing, do not use that number.
- Up to four read calls may run at the same time.

**Steps 1–4 only read. Step 5 sends emails, only after an explicit yes.** Never marks a quote accepted or declined, converts it, creates a subscription or invoice, changes a quote or offers a discount.

Arguments: `organization` (id or name; default org if omitted) · `customer name` (only this customer's quotes) · period `last-90-days` (default) or `last-6-months`.

General questions ("how soon should I follow up?"): answer from [quote-follow-ups.md](references/quote-follow-ups.md) without calling Zoho Billing, then offer to check their quotes. Otherwise read that file only at Step 4.

**Open**: "Here's where your quotes stand and which ones to follow up. Nothing is sent until you approve it." **Close** with what is not done yet (e.g. "Say **'follow up 1 to 3'** to draft the emails.").

**Shortcut:** user names quotes → Step 1, then Step 3 for those. User names a customer → Steps 2 and 3 with `customer_name`. Discounts and winning ("what discount wins deals?", "what price should I give?") or "which quotes matter most?" → Step 1, then [discount-analysis.md](references/discount-analysis.md).

## Workflow

### 1. Pick the organization

Org ID given → `ZohoBilling_Get_an_Organization` with `{ "path_variables": { "organization_id": "<id>" } }`. Else `ZohoBilling_List_all_Organizations` (no arguments): the named org, else `is_default_org` `true`. On failure ("account is disabled", no access) report in one line and stop. Keep `organization_id`, `name`, `mode` (`test`/`live`), `currency_code`; say which org and mode in one line.

### 2. Pipeline totals

`<from>` = today − 90 days (180 for `last-6-months`), `<to>` = today. Six `ZohoBilling_List_all_Quotes` calls, one per `<status>`: `draft`, `sent`, `accepted`, `declined`, `expired`, `invoiced`. For `sent` and `accepted` leave out `date_start`/`date_end`: a quote still waiting is open whatever its date, and older ones were missed (tested live 2026-12); count them in the pipeline but use only dated quotes for the win rate:

```json
{ "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" }, "query_params": { "status": "<status>", "date_start": "<from>", "date_end": "<to>", "response_option": 3 } }
```

One customer: add `"customer_name": "<name as the user wrote it>"` (no lookup needed); nothing returned → say no quotes were found for that name. All 0 → "<organization> has no quotes dated since <from>. Quotes are under **Sales → Quotes** in Zoho Billing; a quote can start a new subscription, change an existing one or bill a one-time charge." and stop.

Stages: `sent` = waiting; `expired` = not answered by expiry (not a refusal); `accepted` = agreed, not converted; `invoiced` = converted to invoice or subscription.

If `sent` > 0: two more totals calls with `"status": "sent"` and `"estimate_type"` = `new_subscription`, then `update_subscription` (waiting value that would start or upgrade subscriptions).

**Win rate** = (accepted + invoiced) ÷ (accepted + invoiced + declined + expired), by count; only when the divisor ≥ 5, else "Not enough decided quotes yet".

### 3. Rank the quotes

Rows only for stages above 0: `sent`, then `accepted` (`draft` and `expired` only if asked):

```json
{ "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" }, "query_params": { "status": "sent", "date_start": "<from>", "date_end": "<to>", "sort_column": "date", "sort_order": "A", "page": 1, "per_page": 20 } }
```

Keep only `estimate_id`, `estimate_number`, `customer_id`, `customer_name`, `date`, `created_time`, `expiry_date`, `total`, `currency_code`, `is_viewed_by_client`, `client_viewed_time`, `is_viewed_in_mail`, `mail_last_viewed_time`, `is_emailed`.

- **Seen**: `is_viewed_by_client` or `is_viewed_in_mail` is `true`. **Last seen**: later of `client_viewed_time`, `mail_last_viewed_time`.
- **Days waiting**: today − later of `date` and the date part of `created_time`.
- **Upgrade**: if the Step 2 upgrade count > 0, fetch those rows once (same call + `"estimate_type": "update_subscription"`) and mark them (warmest quotes).
- `total` 0 → leave out; under the table: "<number> has no amount: check it in Zoho Billing".

**Priority** per `sent` quote, first match:

| Priority | When | Next step |
|---|---|---|
| **Now** | `expiry_date` within 7 days | Expires in <n> days · Follow up |
| **Too early** | Waiting under 3 days | Wait |
| **Now** | Seen and waiting 7+ days | Seen <date>, no answer · Follow up |
| **This week** | Waiting 7 to 30 days | Waiting <n> days · Follow up |
| **Going cold** | Waiting over 30 days and not seen in the last 30 days | Ask once more, else mark declined |
| **Last try** | Waiting over 30 days, seen in the last 30 days | Ask what is holding it back |
| — | Waiting 3 to 6 days | Check-in |

Next-step notes (joined with ` · `):
- **Call**: the 3 largest **Now**/**This week** quotes seen 14+ days ago with no answer.
- "Upgrade" for upgrade quotes; "Not emailed yet" when `is_emailed` is `false`.
- "Consider a concession" on **Last try** and the 3 largest **Going cold**; never name a discount or price.

**Expected close value** = `total` × close chance; close chance = win rate (50% if not enough decided), ×1.2 if seen in last 14 days or upgrade, ×0.5 **Last try**, ×0.25 **Going cold**, cap 90%. Staleness = 1 − close chance ÷ starting rate, only if asked.

Sort by priority; within it upgrades first, then expected close value desc. Accepted quotes last with **Convert in Zoho Billing**. Dates as `15 Dec 2026`.

> **<organization>: quotes since <from>** (<currency>)
> Not sent: <n> · <v> | Waiting: <n> · <v> | Accepted, not converted: <n> · <v>
> Converted: <n> · <v> | Declined: <n> | Expired: <n> · **Win rate <x>%** (or **Win rate: not enough decided quotes yet**)
> Waiting: <n> new subscriptions · <v> | <n> upgrades · <v> | <n> one-time or invoice quotes · <v>
> Expected to close: <v> of <v> waiting (heuristic)
> Going cold: <n> · <v> (waiting over 30 days, not seen lately)

One-time = waiting − new − upgrades; omit zero parts (both subscription counts 0, e.g. an invoice-only business → leave out the whole Waiting split line); omit Going cold line when 0.

| # | Quote | Customer | Value | Next step |
|---|---|---|---|---|
| 1 | QT-000017 | Pinnacle Tech Park | 3,20,000 | Now · Expires in 4 days |

One-line notes when they apply: customer with 2+ waiting quotes ("one conversation can cover them"); drafts exist ("<n> quotes were never sent; send them first, or say `show drafts`"); **Going cold** exist ("ask once more, then mark them declined so the pipeline shows what can really close"); accepted not converted ("<n> accepted quotes worth <v> are not converted, so nothing has started billing: convert each in Zoho Billing").

> **Which quotes should I follow up?** `follow up <real row numbers>` · `follow up all` (skips Too early) · `show expired` · `none`

### 4. Draft the follow-ups

Read [quote-follow-ups.md](references/quote-follow-ups.md): make its two calls per chosen quote (side by side), hold back bounced and recently emailed quotes, and draft one email per quote in its compact format.

### 5. Send only what is approved

No drafts left → "No emails to send." with the reason (bounced, emailed recently, too early, no email) and stop; for bounces add "Fix the address in Zoho Billing, then run this again."

Else show (real draft numbers):

> **Nothing has been sent yet.** `send all` · `send 1, 3` · `edit 1` / `show 1` · `none`

If `mode` is `live`, add above: "<organization> is a live organization: these go to real customers." Before sending, list `1. <customer> → <email> · <quote>`, then "<E> emails", and ask for a final yes. Then one `ZohoBilling_Email_a_Quote` call per quote:

```json
{ "headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" }, "path_variables": { "estimate_id": "<id>" }, "body": { "to_mail_ids": ["<email>"], "subject": "<subject>", "body": "<body as simple HTML>" } }
```

- One send per turn; read its reply first. On failure stop, report sent/not sent, no retry.
- Finish with `# | Customer | Quote | Result` and: "'Sent' means the email left Zoho Billing. The customer can accept or decline from the link."

## Make it automatic

End with one line unless the user already declined it this session: "Want this every Monday without asking? **automate-tasks** can email you quotes waiting more than 7 days or expiring that week on a schedule. Nothing is created until you approve it." On yes, pass automate-tasks the need in one sentence (what, threshold, timing, who gets the email).

## Rules

- **Only live Zoho Billing data** from this conversation. Blocked, unapproved or failed call → say so and stop that part. Never use files, logs, earlier runs or memory.
- Narrow terminal: tables ≤ 5 short columns; drafts and emails as numbered lines.
- No repeated calls: reuse totals and rows; look up the org once.
- Never send to an address the user has not seen in the confirmation list. Never change, accept, decline or convert a quote; never invent a discount, deadline or price.
- Never add amounts in different currencies; show currency per amount if mixed.

## Known limits

- Customers accept or decline via the quote link or portal; converting is done in Zoho Billing.
- Follow-ups go out only when this skill runs; Steps 1–3 only read, so they can be scheduled.
