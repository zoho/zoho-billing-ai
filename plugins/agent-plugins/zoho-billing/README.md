# Zoho Billing plugin

**Ask about your Zoho Billing business in plain words and get the answer plus the next step: who to chase, what is at risk, how the month went.** It works for businesses that only send invoices and for subscription businesses.

Claude reads your Zoho Billing data and changes nothing on its own. Any email or change is shown to you first and happens only after you say yes.

> This plugin helps with billing, collections and retention work. It does not give financial, legal or tax advice. Try it on a Zoho Billing test organization first.

## Get started

You need a Zoho Billing organization (try a test organization first) and Claude Code, Cowork or Codex.

**1. Connect Zoho Billing**

- **Claude** (claude.ai, Desktop, Cowork, Claude Code): add the [Zoho Billing connector](https://claude.ai/directory/zohobilling) from Settings → Connectors and sign in with your Zoho account.
- **Other MCP clients** (ChatGPT, Cursor, VS Code and more): create a Zoho MCP server for Zoho Billing and add its URL to your client. Follow [zoho/zoho-billing-mcp](https://github.com/zoho/zoho-billing-mcp) or the [Zoho Billing MCP help page](https://www.zoho.com/billing/help/ai/mcp.html). That server URL contains a key: keep it private. The tools to enable are listed under [Your own Zoho MCP server](#your-own-zoho-mcp-server).

**2. Install the plugin**

- **Cowork:** Settings → Plugins → Add plugin → paste `https://github.com/zoho/zoho-billing-ai` → **zoho-billing**.
- **Codex:** Plugins → **Add More** → paste `https://github.com/zoho/zoho-billing-ai` → **Add Marketplace** → **Install** next to **zoho-billing**.
- **Claude Code:** run these, then `/mcp` to check Zoho Billing is connected:

```bash
claude plugin marketplace add zoho/zoho-billing-ai
```

```bash
claude plugin install zoho-billing@zoho-billing-ai
```

Upgrading from `billing-skills` or one of the agents? [Remove them first](#moving-from-the-earlier-plugins), or Claude answers every request twice.

**3. Ask**

Start a new chat (an open chat keeps the skills it started with) and ask:

> How is my business doing?

## What you can ask

| Area | For example |
|---|---|
| Setup and help | "What plans do we have?" · "Set up billing for my business, here's my website" · "Can Zoho Billing do X?" · "Automatically add a late fee" · "Did my workflows run?" |
| How the business is doing | "How is my business doing?" · "Prepare a business report for last quarter" · "Who are my top customers?" |
| Getting paid | "Who owes me the most? Send reminders" · "What's our DSO?" · "How much cash comes in next month?" |
| Selling | "Which plan fits this customer?" · "Create a quote for Acme" · "Upgrade Acme to Pro" · "What discount wins deals?" |
| Subscriptions | "What drove MRR?" · "How much revenue is at risk in the next 30 days?" · "Why did customers cancel?" |

There are 24 skills in all. Just ask, and Claude picks the right one, or type `/zoho-billing:` to pick one yourself.

**All 24 skills:**

| Skill | Try asking | Changes anything? |
|---|---|---|
| `automate-tasks` | *Add a late fee to overdue invoices* · *Flag VIP customers* · *Did my workflow run* | After your yes: create custom fields, functions with their triggers, schedules and buttons (switched off until tested), switch them on, re-run failed functions, run a schedule now |
| `business-performance` | *How is my business doing* · *Monthly business review* · *Weekly KPIs* | No: read-only |
| `business-report` | *Quarterly report* · *Monthly report* · *Board pack* | After your yes: make a presentation and send the report by email (Zoho Show and Zoho Mail first, or another connected tool) |
| `cash-forecast` | *How much cash is coming in* · *Cash forecast* · *Cash flow next 90 days* | No: read-only |
| `chase-overdue-invoices` | *Who owes me money* · *Send payment reminders* · *Remind customers automatically* | After your yes: set up automatic reminders, email an invoice reminder, turn off automatic reminders |
| `check-customer-account` | *Tell me about &lt;customer&gt;* · *What plan is &lt;customer&gt; on* · *Customer says they paid* | No: read-only |
| `collection-performance` | *Collection health* · *Collections review* · *What is our DSO* | No: read-only |
| `failed-payments` | *Dunning report* · *Which payments are failing* · *Most common error codes* | No: propose-only |
| `follow-up-quotes` | *Which quotes are pending* · *Follow up on my quotes* · *What discount wins deals* | After your yes: email a quote follow-up |
| `manage-subscriptions` | *Upgrade Acme to Pro* · *Pause this subscription* · *Cancel at term end* | After your yes: change the plan, quantity, add-ons or coupon, pause, resume, postpone, cancel or reactivate, add a charge or note, switch auto-collect |
| `new-sale` | *Create a quote for Acme* · *Start a subscription* · *Send a payment link* | After your yes: create a customer, quote, subscription, invoice, payment link, payment, credit note or refund, and email the quote or invoice |
| `onboarding-guide` | *What plans do we have* · *List our add-ons* · *Onboard my business* | After your yes: create plans, create products, create add-ons, create items |
| `project-alerts` | *How are my projects doing* · *Any project over budget* · *What can I bill* | No: read-only |
| `recommend-plan` | *Which plan fits this customer* · *What should I sell them* | No: read-only |
| `refund-analysis` | *Refund report* · *Why are refunds up* · *Refund spike* | No: read-only |
| `renewals-and-upgrades` | *Upcoming renewals* · *Who should upgrade* · *What else can I sell them* | No: read-only |
| `revenue-recognition` | *Revenue recognition* · *Deferred revenue* · *Rev-rec close* | No: read-only |
| `sales-analysis` | *Who are my top customers* · *Best-selling plans* · *Sales by salesperson* | No: read-only |
| `save-at-risk-customers` | *Who am I about to lose* · *Revenue at risk* · *Cards expiring* | After your yes: create a card-update link |
| `subscription-metrics` | *What drove MRR* · *Quick ratio* · *What's our ARR* | No: read-only |
| `trial-conversions` | *Trials expiring* · *Active trials* · *Which trials to follow up* | No: read-only |
| `unused-credits` | *Apply credit notes to invoices* · *Unapplied payments* · *Customer credits* | After your yes: apply credits to invoices |
| `why-customers-cancel` | *Why did customers cancel* · *Churn analysis* · *Cancellation reasons* | No: read-only |
| `win-back-offers` | *Run retention* · *What should we offer cancelling customers* · *Who should I win back* | No: propose-only |

<details>
<summary><b>Terms you'll see</b></summary>

| Term | Meaning |
|---|---|
| DSO | Days sales outstanding: on average, how many days customers take to pay. Zoho Billing reports it for complete months, quarters and years only, so "DSO this month" shows last month, labelled as such. |
| MRR / ARR | Monthly / annual recurring revenue from subscriptions. |
| NRR | Net revenue retention: the recurring revenue you keep from existing customers after upgrades, downgrades and cancellations, as a share of where they started. Over 100% means they are spending more. |
| Quick ratio | MRR gained (new, upgrades, reactivations) divided by MRR lost (downgrades, cancellations). Above 4 is efficient growth; below 1 means shrinking. |
| LTV | Lifetime value: the revenue a customer brings over their time with you. |
| Churn | Customers who left: *voluntary* when they cancelled, *involuntary* when a payment failed. |
| Dunning | Retrying a failed payment and reminding the customer to fix it. |
| Deferred revenue | Money billed for service you haven't delivered yet. |
| Read-first | The promise behind every skill: it reads your data and proposes, and nothing is sent or changed until you say yes. |
| Read-only | A skill that never changes anything, even with your yes. |
| Propose-only | A skill that recommends actions for a person to carry out in Zoho Billing; it doesn't perform them itself. |
</details>

> **Currency:** default rule amounts come in US dollars, rupees, euros and pounds, matched to your organization's currency. Billing in another currency? Set yours once: see [Change the thresholds](#change-the-thresholds).

> **Tip:** Name the organization, the period and the customer when they matter, for example "Who owes me the most in Zylker, as of the end of last month?". Without a name, Claude uses your default organization and tells you which one.

## Safe by design

- **Read-first.** Nothing is sent, created or changed without your explicit yes.
- **What can't be undone.** An email that has gone out (an invoice reminder, a quote follow-up, a business report) can't be recalled. Card-update links are created, not sent: you choose whether to share them. Payments recorded, refunds, charges and cancellations made now (new-sale, manage-subscriptions) move or stop real money: undo them in Zoho Billing only where it allows. Automations built by automate-tasks act on real records each time they run once switched on; they stay off until you have tested one. Everything else the skills create (automatic reminders, applied credits, quotes, invoices, plans, products, add-ons, items, custom fields, functions, schedules, buttons) is an ordinary Zoho Billing record you can change or remove there.
- **Test or live is always named.** Claude says which organization it is using, and warns you again before any change in a live one.
- **Emails go out through Zoho.** Invoice reminders and quotes are sent by Zoho Billing, using your organization's email settings. The business report email is sent from the mail account you choose (Zoho Mail first, or another connected one, such as Gmail or Outlook), after you approve it.
- **No keys, cards or bank details.** You sign in through the connector. Card details are entered only on Zoho Billing's own pages.
- **Numbers from Zoho Billing, checked by you.** Answers start from what Zoho Billing returns, and if a call fails Claude says so. Some figures are worked out by Claude (quick ratio, cash forecasts, rankings, likely causes) and can be wrong, so check key figures against the Zoho Billing report before sharing them. The revenue recognition check is not an audit.
- **Read-first is how the skills behave, not a lock.** Claude asks before every change, and in Claude Code you also approve each tool call unless you allowed it in advance. To make changes impossible, use the permission settings below.

### Limit what MCP clients can do

There are two places to set this. Neither limits which modules or fields are shared: they decide which kinds of operations are allowed.

**1. In your Zoho Billing organization** (applies to every MCP client: the Claude connector, Codex and your own Zoho MCP server). An admin opens **Settings → Organization → AI Control Center → Preferences → Configure MCP Server Access Permission**:

| Setting | What it allows |
|---|---|
| **Allow Access** switch | Whether MCP clients can connect to this organization at all |
| **Read / Get** | Read and retrieve records |
| **Create / Update** | Create records and change existing ones |
| **Delete** | Permanently remove records; deleted data may not be recoverable |

Tick the operations you want, then **Save**.

**2. Where you connect:**

- **Claude's Zoho Billing connector** has no operation settings of its own: in Claude, you allow or ask for each tool.
- **Your own Zoho MCP server**: open the server → **Tools → Permitted Actions → Update Actions**, and allow **View**, **Create & Update** and **Delete** as needed. You can also enable only the tools you want (see [Your own Zoho MCP server](#your-own-zoho-mcp-server)).

**What the skills need:**

- **Read / Get only:** all read-only skills work, and propose-only skills still list their actions. Steps that send, create or change something fail, and Claude says which step it couldn't do.
- **Create / Update:** needed for every write the skills make after your approval: reminder and quote emails, credits applied, new sales, subscription changes, catalog setup and automations.
- **Delete:** the skills never delete records. Undoing a scheduled subscription change (manage-subscriptions) uses `ZohoBilling_Delete_Scheduled_Changes_of_a_Subscription` and may need it.

## Change the thresholds

Eleven skills follow rules from files in `config/`:

- [`retention-matrix.yaml`](config/retention-matrix.yaml): the offer for each cancelling customer, by value and tenure (win-back-offers).
- [`recovery-matrix.yaml`](config/recovery-matrix.yaml): the action for each abandoned cart and lost signup, by value and age (save-at-risk-customers).
- [`decision-matrix.yaml`](config/decision-matrix.yaml): how to prevent each kind of payment failure (failed-payments), and the renewal amount that makes an expiring card high value (save-at-risk-customers).
- [`report-checks.yaml`](config/report-checks.yaml): when to warn that MRR does not carry over from month to month (subscription-metrics, business-performance, business-report), when Zoho's DSO and owed ÷ sales disagree (collection-performance, business-report), and the revenue recognition thresholds (revenue-recognition).
- [`selling-rules.yaml`](config/selling-rules.yaml): how far over budget a plan may go (recommend-plan), how often products must be bought together to suggest cross-sell (renewals-and-upgrades), and the discount bands compared (follow-up-quotes).

`selling-rules.yaml` has no amounts, so it needs no currency rules. The others have amounts in US dollars (a "high-value" customer has a lifetime value of 5,000 or more), plus ready-made amounts for INR, EUR and GBP that the skill picks by your organization's currency. In any other currency, the skill uses the US dollar amounts or asks which to use, and says so.

**To set your own rules once, for every chat**, write them in plain words where Claude keeps standing instructions. Copy a line and put in your own currency and amounts:

```text
Zoho Billing rules (USD): high-value customers have a lifetime value above $10,000, medium above $2,000. Abandoned carts and lost signups above $2,000 are high value, above $400 medium.
```

```text
Zoho Billing rules (INR): high-value customers have a lifetime value above ₹4,00,000, medium above ₹80,000. Abandoned carts and lost signups above ₹80,000 are high value, above ₹16,000 medium.
```

- **Claude and Cowork:** paste that into a Project's instructions and chat inside that Project.
- **Claude Code:** add it to `~/.claude/CLAUDE.md`.

The skill says which amounts it used, and your rules survive plugin updates.

**For one run**, say the rule in your request: *"Run retention, high value is above ₹4,00,000"*.

Editing the files in the installed plugin (in Claude Code, `~/.claude/plugins/cache/<marketplace>/zoho-billing/<version>/config/`) also works, but each update installs a new version folder and your edits are lost.

## Your own Zoho MCP server

For Codex and other MCP clients, or Claude if you want to pick the tools yourself.

1. Sign in to [Zoho MCP](https://www.zoho.com/mcp/) with your Zoho Billing account, create a server, and open **Connect** to copy its **Server URL**.
2. Under **Tools**, enable the tools below. Always include `ZohoBilling_List_all_Organizations` and `ZohoBilling_Get_an_Organization`. For read-only use, enable only the read tools.
3. Add the Server URL to your client as a remote (HTTP) MCP server. In Codex: `codex mcp add`, or `[mcp_servers.<name>]` in `~/.codex/config.toml`.

> **Warning:** the Server URL contains an API key. Don't commit it or paste it into a chat. If it leaks, open **Connect → Regenerate API Key** in Zoho MCP and update every client. Use one Zoho Billing connection per assistant; with two, it sees duplicate tools.

Zoho MCP logs every tool call (open the server → **Logs**). If a skill needs a tool your server doesn't have, it stops and names it. Tool names were checked against the Zoho Billing connector in December 2026.

<details>
<summary>Tools to enable</summary>

**Read tools (103).** Enough for 15 of the 24 skills, the ones that change nothing in Zoho Billing, and for the read steps of the rest:

```text
ZohoBilling_Get_AR_Aging_Details_Report
ZohoBilling_Get_AR_Aging_Summary_Report
ZohoBilling_Get_Abandoned_Carts_Report
ZohoBilling_Get_Active_Customers_Report
ZohoBilling_Get_Active_Trials_Report
ZohoBilling_Get_Bad_Debt_Report
ZohoBilling_Get_Card_Expiry_Report
ZohoBilling_Get_Churn_Breakdown_Report
ZohoBilling_Get_Churned_Subscriptions_Report
ZohoBilling_Get_Collections_Effectiveness_Index_Report
ZohoBilling_Get_Countrywise_Activations_Report
ZohoBilling_Get_Countrywise_Cancellations_Report
ZohoBilling_Get_Countrywise_Refund_Report
ZohoBilling_Get_Credit_Note_Details_Report
ZohoBilling_Get_Customer_Balances_Report
ZohoBilling_Get_Customer_Payments_Report
ZohoBilling_Get_Days_Sales_Outstanding_Report
ZohoBilling_Get_Deferred_Revenue_Details_Report
ZohoBilling_Get_Deferred_Revenue_Report
ZohoBilling_Get_Deferred_Revenue_by_Customer_Report
ZohoBilling_Get_Email_Content_of_a_Quote
ZohoBilling_Get_Expenses_by_Category_Report
ZohoBilling_Get_Gross_ARR_Report
ZohoBilling_Get_Gross_MRR_Report
ZohoBilling_Get_Invoice_Details_Report
ZohoBilling_Get_Involuntary_Churn_Details_Report
ZohoBilling_Get_LTV_Report
ZohoBilling_Get_Lost_Opportunities_Report
ZohoBilling_Get_MRR_Report
ZohoBilling_Get_Net_Revenue_Retention_Rate_Report
ZohoBilling_Get_Non-Renewing_Subscriptions_Report
ZohoBilling_Get_Payment_Failures_Report
ZohoBilling_Get_Payment_Failures_Summary_Report
ZohoBilling_Get_Prepaid_Funds_Details_Report
ZohoBilling_Get_Productwise_Activations_Report
ZohoBilling_Get_Productwise_Cancellations_Report
ZohoBilling_Get_Productwise_Refund_Report
ZohoBilling_Get_Productwise_Revenue_Report
ZohoBilling_Get_Project_Summary_Report
ZohoBilling_Get_Recognized_Revenue_Details_Report
ZohoBilling_Get_Recognized_Revenue_Report
ZohoBilling_Get_Recognized_Revenue_by_Customer_Report
ZohoBilling_Get_Refund_History_Report
ZohoBilling_Get_Refund_Policy_Details_Report
ZohoBilling_Get_Renewal_Failure_Report
ZohoBilling_Get_Retainer_Invoice_Details_Report
ZohoBilling_Get_Revenue_Retention_Cohort_Report
ZohoBilling_Get_Revenue_Waterfall_Details_Report
ZohoBilling_Get_Revenue_Waterfall_Report
ZohoBilling_Get_Revenue_by_Country_Report
ZohoBilling_Get_Sales_Details_by_Addon_Report
ZohoBilling_Get_Sales_Details_by_Plan_Report
ZohoBilling_Get_Sales_Summary_Report
ZohoBilling_Get_Sales_by_Addon_Report
ZohoBilling_Get_Sales_by_Customer_Report
ZohoBilling_Get_Sales_by_Item_Report
ZohoBilling_Get_Sales_by_Plan_Report
ZohoBilling_Get_Sales_by_Salesperson_Report
ZohoBilling_Get_Subscription_Expiry_Report
ZohoBilling_Get_Subscription_Retention_Rate_Report
ZohoBilling_Get_Subscriptions_Dunning_Report
ZohoBilling_Get_Subscriptions_Report
ZohoBilling_Get_Subscriptions_Summary_Report
ZohoBilling_Get_Time_to_Pay_Report
ZohoBilling_Get_Timesheet_Details_Report
ZohoBilling_Get_Trial_Conversion_Report
ZohoBilling_Get_Upcoming_Renewal_Details_Report
ZohoBilling_Get_Upcoming_Workflows_Report
ZohoBilling_Get_Usage_Record_Details_Report
ZohoBilling_Get_Workflow_Logs_Report
ZohoBilling_Get_a_Credit_Note
ZohoBilling_Get_a_Customer
ZohoBilling_Get_a_Project
ZohoBilling_Get_a_Quote
ZohoBilling_Get_a_Subscription
ZohoBilling_Get_an_Invoice
ZohoBilling_Get_an_Organization
ZohoBilling_List_all_Addons
ZohoBilling_List_all_Comments_of_a_Quote
ZohoBilling_List_all_Contact_Persons
ZohoBilling_List_all_Custom_Buttons
ZohoBilling_List_all_Custom_Fields
ZohoBilling_List_all_Custom_Function_Execution_History
ZohoBilling_List_all_Custom_Functions
ZohoBilling_List_all_Custom_Scheduler_Execution_History
ZohoBilling_List_all_Custom_Schedulers
ZohoBilling_List_all_Email_Alert_Execution_History
ZohoBilling_List_all_Email_Alerts
ZohoBilling_List_all_Expenses
ZohoBilling_List_all_Invoices
ZohoBilling_List_all_Invoices_of_a_Project
ZohoBilling_List_all_Items
ZohoBilling_List_all_Organizations
ZohoBilling_List_all_Payments
ZohoBilling_List_all_Plans
ZohoBilling_List_all_Products
ZohoBilling_List_all_Projects
ZohoBilling_List_all_Quotes
ZohoBilling_List_all_Subscriptions
ZohoBilling_List_all_Time_Entries
ZohoBilling_Search_Customers
ZohoBilling_Search_Error_Categories
ZohoBilling_View_Scheduled_Changes_of_a_Subscription
```

Only want some skills? These are the read tools each one needs; every skill also needs `ZohoBilling_List_all_Organizations`:

| Skill | Read tools |
|---|---|
| `automate-tasks` | `Get_Upcoming_Workflows_Report`, `Get_Workflow_Logs_Report`, `Get_an_Organization`, `List_all_Custom_Buttons`, `List_all_Custom_Fields`, `List_all_Custom_Function_Execution_History`, `List_all_Custom_Functions`, `List_all_Custom_Scheduler_Execution_History`, `List_all_Custom_Schedulers`, `List_all_Email_Alert_Execution_History`, `List_all_Email_Alerts` |
| `business-performance` | `Get_AR_Aging_Summary_Report`, `Get_Active_Customers_Report`, `Get_Churn_Breakdown_Report`, `Get_Countrywise_Activations_Report`, `Get_Countrywise_Cancellations_Report`, `Get_Credit_Note_Details_Report`, `Get_Customer_Payments_Report`, `Get_Invoice_Details_Report`, `Get_MRR_Report`, `Get_Payment_Failures_Report`, `Get_Productwise_Activations_Report`, `Get_Productwise_Cancellations_Report`, `Get_Refund_History_Report`, `Get_Renewal_Failure_Report`, `Get_Sales_Summary_Report`, `Get_Sales_by_Customer_Report`, `Get_Sales_by_Item_Report`, `Get_Subscriptions_Summary_Report`, `Get_an_Organization` |
| `business-report` | `Get_AR_Aging_Summary_Report`, `Get_Active_Customers_Report`, `Get_Bad_Debt_Report`, `Get_Churn_Breakdown_Report`, `Get_Credit_Note_Details_Report`, `Get_Customer_Payments_Report`, `Get_Days_Sales_Outstanding_Report`, `Get_Expenses_by_Category_Report`, `Get_MRR_Report`, `Get_Net_Revenue_Retention_Rate_Report`, `Get_Recognized_Revenue_Report`, `Get_Refund_History_Report`, `Get_Sales_Summary_Report`, `Get_Sales_by_Customer_Report`, `Get_Sales_by_Item_Report`, `Get_Sales_by_Plan_Report`, `Get_an_Organization` |
| `cash-forecast` | `Get_AR_Aging_Details_Report`, `Get_Time_to_Pay_Report`, `Get_Upcoming_Renewal_Details_Report`, `Get_an_Organization` |
| `chase-overdue-invoices` | `Get_AR_Aging_Details_Report`, `Get_AR_Aging_Summary_Report`, `Get_Bad_Debt_Report`, `Get_Payment_Failures_Report`, `Get_Time_to_Pay_Report`, `Get_an_Organization`, `List_all_Contact_Persons`, `List_all_Email_Alert_Execution_History`, `List_all_Email_Alerts`, `List_all_Invoices` |
| `check-customer-account` | `Get_AR_Aging_Details_Report`, `Get_Payment_Failures_Report`, `Get_Subscriptions_Dunning_Report`, `Get_a_Credit_Note`, `Get_a_Customer`, `Get_a_Subscription`, `Get_an_Invoice`, `Get_an_Organization`, `List_all_Invoices`, `List_all_Payments`, `List_all_Subscriptions`, `Search_Customers`, `Search_Error_Categories` |
| `collection-performance` | `Get_AR_Aging_Summary_Report`, `Get_Collections_Effectiveness_Index_Report`, `Get_Customer_Payments_Report`, `Get_Days_Sales_Outstanding_Report`, `Get_Revenue_by_Country_Report`, `Get_Sales_Summary_Report`, `Get_an_Organization` |
| `failed-payments` | `Get_Payment_Failures_Report`, `Get_Payment_Failures_Summary_Report`, `Get_Subscriptions_Dunning_Report`, `Get_an_Organization` |
| `follow-up-quotes` | `Get_Email_Content_of_a_Quote`, `Get_Sales_by_Customer_Report`, `Get_a_Quote`, `Get_an_Organization`, `List_all_Comments_of_a_Quote`, `List_all_Quotes` |
| `manage-subscriptions` | `Get_a_Subscription`, `Get_an_Organization`, `List_all_Addons`, `List_all_Plans`, `List_all_Subscriptions`, `Search_Customers`, `View_Scheduled_Changes_of_a_Subscription` |
| `new-sale` | `Get_AR_Aging_Details_Report`, `Get_a_Customer`, `Get_a_Quote`, `Get_an_Organization`, `List_all_Addons`, `List_all_Invoices`, `List_all_Items`, `List_all_Payments`, `List_all_Plans`, `Search_Customers` |
| `onboarding-guide` | `Get_an_Organization`, `List_all_Addons`, `List_all_Items`, `List_all_Plans`, `List_all_Products` |
| `project-alerts` | `Get_Project_Summary_Report`, `Get_Timesheet_Details_Report`, `Get_a_Project`, `Get_an_Organization`, `List_all_Expenses`, `List_all_Invoices_of_a_Project`, `List_all_Projects`, `List_all_Time_Entries` |
| `recommend-plan` | `Get_an_Organization`, `List_all_Addons`, `List_all_Plans` |
| `refund-analysis` | `Get_Countrywise_Refund_Report`, `Get_Productwise_Refund_Report`, `Get_Productwise_Revenue_Report`, `Get_Refund_History_Report`, `Get_Refund_Policy_Details_Report`, `Get_Sales_Summary_Report`, `Get_an_Organization` |
| `renewals-and-upgrades` | `Get_LTV_Report`, `Get_Sales_Details_by_Addon_Report`, `Get_Sales_Details_by_Plan_Report`, `Get_Sales_by_Addon_Report`, `Get_Subscriptions_Report`, `Get_Upcoming_Renewal_Details_Report`, `Get_Usage_Record_Details_Report`, `Get_an_Organization`, `List_all_Plans`, `List_all_Subscriptions` |
| `revenue-recognition` | `Get_Deferred_Revenue_Details_Report`, `Get_Deferred_Revenue_Report`, `Get_Deferred_Revenue_by_Customer_Report`, `Get_Recognized_Revenue_Details_Report`, `Get_Recognized_Revenue_Report`, `Get_Recognized_Revenue_by_Customer_Report`, `Get_Revenue_Waterfall_Details_Report`, `Get_Revenue_Waterfall_Report`, `Get_Sales_Summary_Report`, `Get_an_Organization` |
| `sales-analysis` | `Get_Sales_by_Addon_Report`, `Get_Sales_by_Customer_Report`, `Get_Sales_by_Item_Report`, `Get_Sales_by_Plan_Report`, `Get_Sales_by_Salesperson_Report`, `Get_an_Organization` |
| `save-at-risk-customers` | `Get_Abandoned_Carts_Report`, `Get_Card_Expiry_Report`, `Get_Lost_Opportunities_Report`, `Get_Non-Renewing_Subscriptions_Report`, `Get_Subscription_Expiry_Report`, `Get_Subscriptions_Dunning_Report`, `Get_an_Organization`, `List_all_Subscriptions` |
| `subscription-metrics` | `Get_Gross_ARR_Report`, `Get_Gross_MRR_Report`, `Get_MRR_Report`, `Get_Net_Revenue_Retention_Rate_Report`, `Get_Revenue_Retention_Cohort_Report`, `Get_Subscription_Retention_Rate_Report`, `Get_an_Organization`, `List_all_Subscriptions` |
| `trial-conversions` | `Get_Active_Trials_Report`, `Get_Trial_Conversion_Report`, `Get_an_Organization`, `List_all_Subscriptions` |
| `unused-credits` | `Get_AR_Aging_Details_Report`, `Get_Credit_Note_Details_Report`, `Get_Customer_Balances_Report`, `Get_Customer_Payments_Report`, `Get_Prepaid_Funds_Details_Report`, `Get_Retainer_Invoice_Details_Report`, `Get_an_Invoice`, `Get_an_Organization` |
| `why-customers-cancel` | `Get_Churn_Breakdown_Report`, `Get_Churned_Subscriptions_Report`, `Get_Involuntary_Churn_Details_Report`, `Get_MRR_Report`, `Get_an_Organization` |
| `win-back-offers` | `Get_Churned_Subscriptions_Report`, `Get_Non-Renewing_Subscriptions_Report`, `Get_an_Organization` |

Names in this table leave out the `ZohoBilling_` prefix.

**Write tools (46).** Enable one only if you want that skill's action:

| Skill | Write tools |
|---|---|
| `automate-tasks` | `ZohoBilling_Create_a_Custom_Button`<br>`ZohoBilling_Create_a_Custom_Field`<br>`ZohoBilling_Create_a_Custom_Function`<br>`ZohoBilling_Create_a_Custom_Scheduler`<br>`ZohoBilling_Mark_a_Custom_Function_as_Active`<br>`ZohoBilling_Mark_a_Custom_Function_as_Inactive`<br>`ZohoBilling_Mark_a_Custom_Scheduler_as_Active`<br>`ZohoBilling_Mark_a_Custom_Scheduler_as_Inactive`<br>`ZohoBilling_Mark_an_Email_Alert_as_Active`<br>`ZohoBilling_Mark_an_Email_Alert_as_Inactive`<br>`ZohoBilling_Re-execute_Multiple_Failed_Custom_Functions`<br>`ZohoBilling_Re-execute_a_Failed_Custom_Function`<br>`ZohoBilling_Run_a_Custom_Scheduler_Now`<br>`ZohoBilling_Update_a_Custom_Function`<br>`ZohoBilling_Update_a_Custom_Scheduler` |
| `business-report` | None in Zoho Billing; for the presentation and email, connect Zoho Show and Zoho Mail, or any other presentation and mail connector |
| `chase-overdue-invoices` | `ZohoBilling_Create_an_Email_Alert`<br>`ZohoBilling_Email_an_Invoice`<br>`ZohoBilling_Mark_an_Email_Alert_as_Inactive` |
| `follow-up-quotes` | `ZohoBilling_Email_a_Quote` |
| `manage-subscriptions` | `ZohoBilling_Add_Subscription_Notes`<br>`ZohoBilling_Add_a_Charge_to_a_Subscription`<br>`ZohoBilling_Apply_a_Coupon_to_a_Subscription`<br>`ZohoBilling_Buy_a_One-Time_Addon`<br>`ZohoBilling_Cancel_a_Subscription`<br>`ZohoBilling_Delete_Scheduled_Changes_of_a_Subscription`<br>`ZohoBilling_Pause_a_Subscription`<br>`ZohoBilling_Postpone_the_Renewal_of_a_Subscription`<br>`ZohoBilling_Reactivate_a_Subscription`<br>`ZohoBilling_Remove_a_Coupon_from_a_Subscription`<br>`ZohoBilling_Resume_a_Subscription`<br>`ZohoBilling_Set_Auto-collect_Mode_of_a_Subscription`<br>`ZohoBilling_Update_a_Subscription` |
| `new-sale` | `ZohoBilling_Create_a_Credit_Note`<br>`ZohoBilling_Create_a_Customer`<br>`ZohoBilling_Create_a_Payment`<br>`ZohoBilling_Create_a_Payment_Link`<br>`ZohoBilling_Create_a_Quote`<br>`ZohoBilling_Create_a_Subscription`<br>`ZohoBilling_Create_an_Invoice`<br>`ZohoBilling_Email_a_Quote`<br>`ZohoBilling_Email_an_Invoice`<br>`ZohoBilling_Mark_a_Quote_as_Accepted`<br>`ZohoBilling_Refund_a_Payment` |
| `onboarding-guide` | `ZohoBilling_Create_a_Plan`<br>`ZohoBilling_Create_a_Product`<br>`ZohoBilling_Create_an_Addon`<br>`ZohoBilling_Create_an_Item` |
| `save-at-risk-customers` | `ZohoBilling_Create_a_Hosted_Page_to_Update_Card` |
| `unused-credits` | `ZohoBilling_Apply_Credits_to_an_Invoice` |

</details>

## Update, remove and troubleshoot

**Update** (in Cowork and Codex, use the Plugins screen):

```bash
claude plugin marketplace update zoho-billing-ai
```

```bash
claude plugin update zoho-billing@zoho-billing-ai
```

**Remove:** `claude plugin uninstall zoho-billing@zoho-billing-ai`. Your Zoho Billing connection stays; disconnect it under Settings → Connectors if you no longer need it.

### Moving from the earlier plugins

zoho-billing replaces the plugins this repository offered before: `billing-skills`, `analyst-agent`, `collections-agent`, `dunning-agent`, `onboarding-agent`, `payment-intelligence-agent`, `quote-agent`, `recovery-agent` and `retention-agent`. If you keep any of them installed alongside zoho-billing, the assistant has two skills for the same question and answers twice, so remove them:

1. Run `claude plugin list` and note every plugin from the list above.
2. Remove each one, for example:

   ```bash
   claude plugin uninstall billing-skills@zoho-billing-ai
   ```

In Cowork or Codex, remove them from the Plugins screen.

### Troubleshooting

<details>
<summary>Show common problems and fixes</summary>

| Problem | Fix |
|---|---|
| Claude says it has no Zoho Billing tools | Check the connector is switched on for this chat (**+** → **Connectors**). In Claude Code, run `/mcp`. |
| Connector missing on a Team or Enterprise plan | An Owner must enable it in **Organization settings → Connectors**. |
| `/zoho-billing:` lists no skills | Start a new chat. If they're still missing, restart Claude and check `claude plugin list` shows zoho-billing. |
| The update says "already at the latest version" | Run the marketplace update first, then the plugin update. |
| A number doesn't match my Zoho Billing report | Ask Claude which report and period it used: most gaps are a different period (for example last complete month vs this month), organization or currency. If they match and the number still differs, [open an issue](https://github.com/zoho/zoho-billing-ai/issues/new/choose) without customer data. |
| `401`, "unauthorized" or "account is disabled" | Disconnect and connect again to sign in afresh, and check you picked the right organization. On a Zoho MCP server, check the Server URL is current (it changes when the key is regenerated). |
| Wrong organization's data | Name the organization in your request; otherwise the skills use your default organization and say which. |
| Zoho Billing appears twice | Two connections are active (e.g. the connector and your own server). Disable one in `/mcp` or the connector settings. |
| A skill says a tool is missing | Your own Zoho MCP server doesn't have that tool. Enable it, or use the Zoho Billing connector, which has all tools. |
| A report "is not available" | The feature is switched off in your organization. Ask an admin to enable it. |
| A send, create or change is refused | That operation isn't allowed for MCP clients. An admin can allow **Create / Update** in [AI Control Center](#limit-what-mcp-clients-can-do), or in your own Zoho MCP server's **Permitted Actions**. |
| "Invalid value" or a rejected argument | Update the plugin; if it persists, [open an issue](https://github.com/zoho/zoho-billing-ai/issues) with the skill and the error. |

</details>

## Help and security

- **A skill's answer or install problem:** [open an issue](https://github.com/zoho/zoho-billing-ai/issues). Remove customer names and amounts, and never post your Zoho MCP server URL.
- **Zoho Billing itself:** [Zoho Billing help](https://www.zoho.com/billing/help/). **Your own Zoho MCP server:** support@zohomcp.com.
- **A security problem:** email security@zohocorp.com instead of opening an issue ([Zoho security](https://www.zoho.com/security.html)).
