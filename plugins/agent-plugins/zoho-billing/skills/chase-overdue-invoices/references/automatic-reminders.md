# Automatic invoice reminders

Read only when the user wants reminders to go out on their own ("make this automatic", "remind customers before the due date", "did my automatic reminders go out?"). Builds Zoho Billing email alerts that fire N days before or after each invoice's due date, then checks each one Zoho saved.

Steps A to C only read and ask. Step D creates alerts that email every day from then on, so it runs only after the user approves the schedule. Never send an email directly or write code here.

## Tools for this part

Before step D (the first write), fetch the schema of `ZohoBilling_Create_an_Email_Alert` in one `ZohoMCP_getSchema` call; reads in A to C go directly. The organization is known from the main skill.

| Tool | Read or write |
|---|---|
| `ZohoBilling_List_all_Email_Alerts` | Read |
| `ZohoBilling_Create_an_Email_Alert` | **Write: starts automatic emails** |
| `ZohoBilling_Mark_an_Email_Alert_as_Inactive` | **Write: stops an alert** (only to switch off one Zoho saved wrongly) |
| `ZohoBilling_List_all_Email_Alert_Execution_History` | Read |

Email-alert tools take `organization_id` as a query parameter, not the invoice tools' header.

## A. See what already runs

```json
{ "query_params": { "organization_id": "<organization_id>", "filter_by": "Entity.Invoice", "per_page": 25 } }
```
with `ZohoBilling_List_all_Email_Alerts`. List each active invoice alert in `workflows` in one line (name, timing if shown). Never create a duplicate of a timing already covered.

Say once: "Zoho Billing also has built-in payment reminders (Settings → Reminders & Notifications → Reminders). If those are on, customers could get two emails; keep one or the other."

## B. Ask what to automate

Use the session's multiple-choice tool if any (Claude Code: `AskUserQuestion`), else one numbered list. **Pop-up 1**, three independent questions, one pick each; the owner can type other days under Other ("5 days", "7 and 15 days after"); mark options already running "(already on)":

| Question | Options |
|---|---|
| Remind customers before the due date? | No reminder before · 1 day before · 3 days before · 7 days before |
| Remind customers after the due date? | No reminder after · 1 day after · 7 days after · 15 days after |
| Should your team hear about long-overdue invoices? | No team alert · 15 days overdue · 30 days overdue · 45 days overdue |

- Skip questions whose direction and days the request already gives. A direction without days ("before and after the due date") → always ask its days; never pick a number. Unmentioned questions go in the same pop-up with "No" first.
- Every reminder needs a whole number of days, 1 to 365. Unanswered or no number → ask again only those, saying why ("How many days after the due date should the reminder go out?"). Never fill a missing day with a default.
- Timing already on → drop it ("Already running: 3 days before."); all already on → "All of these already run in <organization>; nothing new to set up." and stop. All "No" → "Nothing to set up." and stop.
- Several numbers → one reminder each. Team-alert day ≤ the last customer reminder after due → point it out once and ask whether to keep it.

**Pop-up 2**, only if a team-alert day was picked: "Which email address should get the team alert?" with exactly two options, the organization's contact email and `No team alert` (another address under Other; a pop-up needs two options). No contact email → ask in plain text. Never guess an address.

Fixed defaults: 09:00 in the organization's time zone; customer reminders attach the invoice PDF.

## C. Show the schedule

One block per alert:

> **1. Due soon** · 3 days before the due date, 09:00 · to the customer · invoice PDF attached
> Subject: Reminder: invoice %InvoiceNumber% is due on %DueDate%
> "Hi %CustomerName%, a friendly reminder that invoice %InvoiceNumber% is due on %DueDate%. The invoice is attached. Thank you, %CompanyName%"
>
> **2. Overdue** · 7 days after the due date, 09:00 · to the customer · invoice PDF attached
> Subject: Payment overdue: invoice %InvoiceNumber%
> "Hi %CustomerName%, invoice %InvoiceNumber% was due on %DueDate% and is still unpaid. Please pay it, or reply with the date you expect to pay. Thank you, %CompanyName%"
>
> **3. Team alert** · 30 days after the due date, 09:00 · to accounts@yourbusiness.com
> Subject: Still unpaid after 30 days: invoice %InvoiceNumber% (%CustomerName%)
> "Invoice %InvoiceNumber% for %CustomerName% was due on %DueDate% and is still unpaid. Time for a call."

Say once: "Words between % signs are filled in by Zoho for each invoice. Each reminder has a rule so it skips invoices that are already paid or void." Use the owner's tone if given; never add late fees, legal threats or service cut-offs unless told to.

Ask "Turn on these reminders?" `Turn on all` · `Change something` · `Not now`. If `mode` is `live`, add above it: "<organization> is live: these will email real customers every day from now on."

## D. Create and check each alert

One at a time, `ZohoBilling_Create_an_Email_Alert`:

```json
{
  "query_params": { "organization_id": "<organization_id>" },
  "body": {
    "workflow_name": "<short name, e.g. Invoice due in 3 days>",
    "description": "<one line: when it fires and to whom>",
    "entity": "invoice",
    "rule_type": "once",
    "date_field": "due_date",
    "day_difference": "<number of days, as text>",
    "day_difference_type": "<before or after>",
    "time": "09:00",
    "rule": {
      "criteria_string": "(1 OR 2 OR 3)",
      "columns": [
        { "index": 1, "field": "status", "comparator": "equal", "value": "sent" },
        { "index": 2, "field": "status", "comparator": "equal", "value": "overdue" },
        { "index": 3, "field": "status", "comparator": "equal", "value": "partially_paid" }
      ]
    },
    "instant_actions": [
      {
        "action_type": "alert",
        "alert_name": "<same short name>",
        "entity": "invoice",
        "attach_pdf": <true for customer alerts, false for the team alert>,
        "recipients": [ <see below> ],
        "email_template": {
          "type": "invoice_notification",
          "template_name": "<same short name>",
          "subject": "<approved subject>",
          "body": "<approved body>"
        }
      }
    ]
  }
}
```

The rule is required: without it Zoho saves the alert with an empty rule and nothing stops an "overdue" email reaching a customer who already paid (saved that way, tested live 2026-12). The rule shape matches an invoice workflow Zoho saved with `status` `equal` `paid`; creating it with these three values has not been tried, so check it as below.

Recipients:
- Customer alerts: `{ "recipient_type": "entity", "recipient_value": "customer_email", "recipient_name": "Customer" }`
- Team alert: `{ "recipient_type": "email", "recipient_value": "<approved address>", "recipient_name": "Team" }`

**Check the returned `workflow` before the next create**: `rule.columns` holds the three status values (empty or missing `rule` = differs), `rule_type` = `once`, `date_field` = `due_date`, `day_difference` and `day_difference_type` as approved, `is_active` = `true`, recipients in `instant_actions` = the approved recipient. (A team address comes back as an additional recipient; same address = match, no mention needed.)

Anything differs → immediately call `ZohoBilling_Mark_an_Email_Alert_as_Inactive` with `{ "query_params": { "organization_id": "<organization_id>" }, "path_variables": { "workflow_id": "<workflow_id>" } }`, tell the owner what Zoho changed, and stop: a wrong automation emails customers every day. A create call fails → stop and show the error in plain words; do not retry with other settings unless asked.

## E. Summary

One line per alert: `✓ Due soon · 3 days before · customer · active`. Then: "Edit wording, timing or recipients any time in Zoho Billing: Settings → Automation → Workflow Rules. To pause one, mark it inactive there." Do not offer the same setup for other organizations; if asked, run the whole flow again there, including the live warning and approval.

## F. Did they go out? (on request)

```json
{ "query_params": { "organization_id": "<organization_id>", "filter_by": "ExecutionDate.Last30Days", "per_page": 25 } }
```
with `ZohoBilling_List_all_Email_Alert_Execution_History`. Count runs by alert and status (sent, failed, skipped); list failures as numbered lines with Zoho's reason. Nothing ran → say so: alerts fire only when an invoice in one of the rule's statuses reaches the set day. Asked to check existing reminders: any invoice alert with an empty `rule` → flag it ("<name> has no rule: it can email customers who already paid") and offer to switch it off and create it again with the rule, after approval.

## Rules

- Tables ≤ 5 short columns; emails and wording as numbered lines or quote blocks.
- **Only invoice due-date alerts** (tested; saved exactly as sent). Never create event-based alerts (in testing "payment declined" was rejected and "card expiring" saved with a different trigger), custom functions, schedulers or webhooks, or Deluge code. For failed payments and expiring cards, point to built-in dunning (Settings → Subscriptions → Dunning Management).
- **One alert at a time, checked before the next**; never parallel creates.
- Never send a team alert to an address the owner did not approve.
- Mark inactive only an alert Zoho saved differently from what was approved.

## Known limits

- Placeholders (`%CustomerName%`, `%InvoiceNumber%`, `%DueDate%`, `%CompanyName%`) follow Zoho's templates; a raw `%...%` in a test email → fix the template in Settings → Automation → Workflow Rules.
- Filtering by invoice amount is possible in Zoho's `rule` but untested, so not offered.
