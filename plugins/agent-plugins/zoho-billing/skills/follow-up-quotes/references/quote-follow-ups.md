# Quote follow-ups: how to draft them

Read this file when the user has picked quotes to follow up, or to answer a general question about following up quotes. General guidance for subscription and service businesses, not legal or sales advice.

## Step 4 calls (per chosen quote, side by side)

Every call includes `"headers": { "X-com-zoho-subscriptions-organizationid": "<organization_id>" }`.

1. `ZohoBilling_List_all_Comments_of_a_Quote` with `{ "headers": {...}, "path_variables": { "estimate_id": "<id>" } }`. In `comments` (newest first): newest `description` starting "Quote emailed" (`transaction_type` `email`) = last email date; `operation_type` `mail_hard_bounce` = bounced. First that applies:
   - Bounced, no later email → list under **Email bounced: check the address in Zoho Billing**; no draft.
   - Emailed in last 3 days → drop: "Emailed on <date>; wait a few days."
2. `ZohoBilling_Get_Email_Content_of_a_Quote` with `{ "headers": {...}, "path_variables": { "estimate_id": "<id>" }, "query_params": { "email_template_id": "" } }` (rejected without `query_params`). In inner `data`: first `to_contacts` entry with `email` = recipient (none → **No email: call instead**); link in `body` containing `CEstimateID=` = quote link.

Then draft one email per remaining quote as below.

## One email per quote

`ZohoBilling_Email_a_Quote` sends the quote it is called on, so each quote gets its own email. The follow-up carries that quote's link, so the customer can open it and accept or decline.

## Stage, by how long the quote has been waiting

| Situation | Stage | Tone |
|---|---|---|
| Sent 3 to 7 days ago, not expiring soon | **Check-in** | Short and helpful. Ask if they have questions. No pressure. |
| Sent more than 7 days ago | **Nudge** | Restate what the quote covers and its value. Ask for a decision or a short call. |
| Expires within 7 days | **Expiry reminder** | Give the expiry date. Ask whether to go ahead or to extend it. |
| Sent less than 3 days ago | Too early | Do not draft unless the user insists. |
| Waiting over 30 days, seen lately | **Last try** | Short. Ask what is holding it back: price, plan or timing. No pressure, no new terms. |
| Waiting over 30 days, not seen lately | **Going cold** | Shortest of all. Ask whether the service is still wanted, or whether to close the quote. |

Match the skill's priority: **Now** with an expiry date in 7 days → Expiry reminder; **Now** (seen, no answer) or **This week** → Nudge; Check-in → Check-in; **Last try** → Last try; **Going cold** → Going cold. A quote marked **Call** gets no email: list it under "Call these" with the customer name and quote value.

Never promise a discount, a free trial, a new deadline or changed terms unless the user tells you to. Never say the price will rise after expiry unless the user says so.

## Each draft

- **To**: the address found for the quote
- **Subject**, always about this email's own quote:
  - Check-in: `Your quote <number> from <organization>`
  - Nudge: `Following up on quote <number>`
  - Expiry reminder: `Quote <number> expires on <expiry date>`
  - Last try: `A question about quote <number>`
  - Going cold: `Is quote <number> still needed?`
  - Never call an email a "second" or "final" follow-up: earlier emails cannot be seen.
- **Body**: greeting with the customer name; this quote's number, value and date; one sentence on what it covers only if the quote data says so; one clear question (any questions, ready to go ahead, or extend the quote); how to answer (the quote link, shown as "View quote <number>", or a reply); sign-off with the organization name.
- **Upgrade quote**: name the change it makes to the current subscription only if the quote data says so; never describe the customer's plan from memory.
- **Quote already opened** (`is_viewed_by_client` or `is_viewed_in_mail` is `true`): you may write "I wanted to check whether you had any questions about it." Never write that you saw them open it.
- **Quote not opened, or never emailed** (`is_emailed` is `false`): add "The quote is linked in this email in case it did not reach you."

Use only amounts and dates from Zoho Billing, always with the currency code (`INR 42,000.00`). Never invent figures.

## Showing the drafts (compact)

1. **One full sample per stage** that appears: subject and full body in a quote block, filled in for the first quote at that stage.
2. **Then one line per quote**, numbered as in the list:
   `2. Acme Ltd → sara@acme.com · Nudge · QT-0012`
3. Under it: "<E> emails."

If the user asks to see a quote's draft, show it in full.

Show drafts as plain text, with the link written as `[View quote <number>]`. The email itself is sent as simple HTML: `<br><br>` between paragraphs, and the link as `<a href="<quote link>">View quote <number></a>`.

## Timing and habits (for questions, not for drafting)

- Follow up 2 to 3 days after sending, again after about a week, and once more before the quote expires. After that, ask whether to close it as declined so the pipeline stays honest.
- Always put an expiry date on a quote: it gives a natural reason to follow up and keeps old prices from being accepted months later.
- A quote that was opened but not answered usually has a question behind it (price, plan, start date). Ask which one; do not resend the same message.
- When a quote is accepted, convert it straight away. An accepted subscription quote that is never converted is a subscription that never starts billing.
- Upgrade quotes (for an existing subscription) are the easiest revenue to win: the customer already pays. Follow them up first when values are close.
- There is no universal healthy win rate; it depends on the market and on how leads arrive. Compare the win rate with the business's own earlier periods, and look at why quotes were declined.
