# Reminder emails: how to draft them

Read this file when the user has picked customers to remind. It sets the wording rules so every reminder is accurate, polite and consistent.

## One email per invoice

`ZohoBilling_Email_an_Invoice` attaches only the invoice it is sent on, so each overdue invoice gets its own email and every invoice reaches the customer attached. A customer with 2 overdue invoices gets 2 emails.

## Stage, from the customer's next step in the ranking

Use the same age bucket as the ranking table (the bucket holding the most of the customer's overdue money; ties go to the older one), so the table and the email always agree:

| Next step in the table | Stage | Tone |
|---|---|---|
| Friendly reminder (1 to 30 days) | **Friendly** | Assume it was missed. Polite, short. Offer help if something is wrong with the invoice. |
| Firm reminder (31 to 60 days) | **Firm** | State the amount and how long it has been overdue. Ask for a payment date this week. |
| Call this week or Call today (61+ days) | **Final notice** | State the amount and the date it was due. Ask for payment or contact within 7 days. Also tell the owner to call this customer. |

Write dates as `15 Dec 2026`.

Use the customer's stage for all of their emails, so the tone is the same in each. Never threaten legal action, late fees or service suspension unless the user tells you to.

## Each draft

- **To**: the address found for the customer
- **Subject**, always about this email's own invoice:
  - Friendly: `Reminder: invoice <number> is past due`
  - Firm: `Payment overdue: <currency> <amount> on invoice <number>`
  - Final notice: `Final notice: <currency> <amount> overdue on invoice <number> since <due date>`
  - Never call an email a "second" or "third" reminder: earlier reminders cannot be seen.
- **Body**: greeting with the customer name; this invoice's number, amount due and due date; one sentence asking for payment or a reply with a payment date; sign-off with the organization name.
- **More than one overdue invoice**: add to each of that customer's emails: "You also have <K> other overdue invoice(s): <numbers>. Each is sent in its own email with the invoice attached. Total overdue: <currency> <total>."
- **Invoice not opened yet** (`is_viewed_by_client` is `false`): add "The invoice is attached in case you did not receive it." Never suggest that an earlier email or reminder was sent.

Use only amounts and dates from Zoho Billing, always with the currency code (`USD 1,250.00`). Never invent figures, discounts or terms.

## Showing the drafts (compact)

1. **One full sample per stage** that appears: subject and full body in a quote block, filled in for the first customer at that stage. If a customer has several invoices, show one of their emails as an extra sample so the "other overdue invoices" line is visible.
2. **Then one line per customer**, numbered as in the list:
   `1. Acme Ltd → billing@acme.com · Final notice · 2 emails (INV-0012, INV-0019)`
3. Under it: "<E> emails to <N> customers."

If the user asks to see a customer's drafts, show all of that customer's emails in full.

## Timing and escalation (for questions, not for drafting)

- A helpful reminder 3 to 7 days **before** the due date prevents many late payments; offer autopilot for it.
- Past 60 days, call instead of emailing again. First check there is no dispute (wrong amount, missing purchase order, service issue), then offer a payment plan in writing.
- Pausing service, collection agencies or legal steps are the owner's decision, only after a final written notice. Doubtful-debt provisioning is a question for their accountant.

