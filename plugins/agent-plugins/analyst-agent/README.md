# Analyst Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`business-performance`](../zoho-billing/skills/business-performance/SKILL.md) skill covers everything this agent does. Don't install both, or Claude answers every request twice.

Full-spectrum business analyst for Zoho Billing. Runs three parallel analysis tracks — Sales Performance (invoices, credit notes, item/plan mix), Collection Performance (payments received, refunds, failure rates), and Subscription Growth (MRR, churn, activations by product and country) — then synthesises them into a single business-health scorecard. Read-only; produces Markdown reports for human review.

| Skill | Role |
|---|---|
| `business-health-orchestrator` | entry point |
| `collection-performance-analysis` | internal step |
| `sales-performance-analysis` | internal step |
| `subscription-growth-analysis` | internal step |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall analyst-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `Get_Countrywise_Activations_Report`, `Get_Countrywise_Cancellations_Report`, `Get_Credit_Note_Details_Report`, `Get_Customer_Payments_Report`, `Get_Invoice_Details_Report`, `Get_MRR_Report`, `Get_Payment_Failures_Report`, `Get_Productwise_Activations_Report`, `Get_Productwise_Cancellations_Report`, `Get_Refund_History_Report`, `Get_Renewal_Failure_Report`, `Get_Sales_by_Item_Report`, `Get_Sales_by_Plan_Report`, `Get_Subscriptions_Summary_Report`, `List_all_Organizations`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`analyst-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
