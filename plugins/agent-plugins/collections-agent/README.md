# Collections Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`collection-performance`](../zoho-billing/skills/collection-performance/SKILL.md) and [`chase-overdue-invoices`](../zoho-billing/skills/chase-overdue-invoices/SKILL.md) skills cover everything this agent does. Don't install both, or Claude answers every request twice.

Collections review for Zoho Billing: measures collection health (DSO, collection effectiveness, billed vs collected, overdue by age), ranks the customers holding overdue money, and sends payment reminders or sets up automatic reminders only after your approval.

| Skill | Role |
|---|---|
| `collections-orchestrator` | entry point |
| `chase-overdue-invoices` | can run on its own |
| `collection-health` | can run on its own |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall collections-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `List_all_Organizations`, `Get_an_Organization`, `Get_AR_Aging_Summary_Report`, `Get_AR_Aging_Details_Report`, `Get_Time_to_Pay_Report`, `Get_Days_Sales_Outstanding_Report`, `Get_Collections_Effectiveness_Index_Report`, `Get_Customer_Payments_Report`, `Get_Sales_Summary_Report`, `Get_Revenue_by_Country_Report`, `List_all_Invoices`, `List_all_Contact_Persons`, `List_all_Email_Alerts`, `List_all_Email_Alert_Execution_History`
- **Write (after approval):** `Email_an_Invoice`, `Create_an_Email_Alert`, `Mark_an_Email_Alert_as_Inactive`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`collections-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
