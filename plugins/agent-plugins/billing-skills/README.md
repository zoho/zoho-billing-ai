# billing-skills

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: it covers all 18 of these skills. Don't install both, or Claude answers every request twice.

18 single-job skills for Zoho Billing — business snapshot, MRR/ARR/NRR, churn reasons, at-risk customers, trials, renewals, quotes, refunds, revenue recognition, bad debt, invoice and subscription lookups, catalog and project alerts.

| This plugin's skill | Use instead |
|---|---|
| `billing-skills:arr-snapshot` | [`zoho-billing:subscription-metrics`](../zoho-billing/skills/subscription-metrics/SKILL.md) |
| `billing-skills:bad-debt-risk` | [`zoho-billing:chase-overdue-invoices`](../zoho-billing/skills/chase-overdue-invoices/SKILL.md) |
| `billing-skills:business-performance` | [`zoho-billing:business-performance`](../zoho-billing/skills/business-performance/SKILL.md) |
| `billing-skills:catalog-browser` | [`zoho-billing:onboarding-guide`](../zoho-billing/skills/onboarding-guide/SKILL.md) |
| `billing-skills:churn-classifier` | [`zoho-billing:why-customers-cancel`](../zoho-billing/skills/why-customers-cancel/SKILL.md) |
| `billing-skills:expansion-opportunities` | [`zoho-billing:renewals-and-upgrades`](../zoho-billing/skills/renewals-and-upgrades/SKILL.md) |
| `billing-skills:follow-up-quotes` | [`zoho-billing:follow-up-quotes`](../zoho-billing/skills/follow-up-quotes/SKILL.md) |
| `billing-skills:invoice-investigator` | [`zoho-billing:check-customer-account`](../zoho-billing/skills/check-customer-account/SKILL.md) |
| `billing-skills:mrr-growth` | [`zoho-billing:subscription-metrics`](../zoho-billing/skills/subscription-metrics/SKILL.md) |
| `billing-skills:nrr-check` | [`zoho-billing:subscription-metrics`](../zoho-billing/skills/subscription-metrics/SKILL.md) |
| `billing-skills:payment-failure-diagnosis` | [`zoho-billing:check-customer-account`](../zoho-billing/skills/check-customer-account/SKILL.md) |
| `billing-skills:project-alerts` | [`zoho-billing:project-alerts`](../zoho-billing/skills/project-alerts/SKILL.md) |
| `billing-skills:refund-analysis` | [`zoho-billing:refund-analysis`](../zoho-billing/skills/refund-analysis/SKILL.md) |
| `billing-skills:renewals-this-week` | [`zoho-billing:renewals-and-upgrades`](../zoho-billing/skills/renewals-and-upgrades/SKILL.md) |
| `billing-skills:revenue-at-risk` | [`zoho-billing:save-at-risk-customers`](../zoho-billing/skills/save-at-risk-customers/SKILL.md) |
| `billing-skills:revenue-recognition-health` | [`zoho-billing:revenue-recognition`](../zoho-billing/skills/revenue-recognition/SKILL.md) |
| `billing-skills:subscription-lookup` | [`zoho-billing:check-customer-account`](../zoho-billing/skills/check-customer-account/SKILL.md) |
| `billing-skills:trial-pulse` | [`zoho-billing:trial-conversions`](../zoho-billing/skills/trial-conversions/SKILL.md) |

**Already installed?** It keeps working but gets no new skills. To move, run `claude plugin uninstall billing-skills@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `Get_AR_Aging_Details_Report`, `Get_AR_Aging_Summary_Report`, `Get_Active_Customers_Report`, `Get_Active_Trials_Report`, `Get_Bad_Debt_Report`, `Get_Card_Expiry_Report`, `Get_Churn_Breakdown_Report`, `Get_Churned_Subscriptions_Report`, `Get_Countrywise_Refund_Report`, `Get_Customer_Payments_Report`, `Get_Deferred_Revenue_Details_Report`, `Get_Deferred_Revenue_Report`, `Get_Deferred_Revenue_by_Customer_Report`, `Get_Email_Content_of_a_Quote`, `Get_Gross_ARR_Report`, `Get_Gross_MRR_Report`, `Get_Involuntary_Churn_Details_Report`, `Get_LTV_Report`, `Get_MRR_Report`, `Get_Net_Revenue_Retention_Rate_Report`, `Get_Non-Renewing_Subscriptions_Report`, `Get_Payment_Failures_Report`, `Get_Productwise_Refund_Report`, `Get_Project_Summary_Report`, `Get_Recognized_Revenue_Details_Report`, `Get_Recognized_Revenue_Report`, `Get_Recognized_Revenue_by_Customer_Report`, `Get_Refund_History_Report`, `Get_Refund_Policy_Details_Report`, `Get_Revenue_Retention_Cohort_Report`, `Get_Revenue_Waterfall_Details_Report`, `Get_Revenue_Waterfall_Report`, `Get_Sales_Details_by_Addon_Report`, `Get_Sales_Summary_Report`, `Get_Sales_by_Addon_Report`, `Get_Sales_by_Customer_Report`, `Get_Sales_by_Item_Report`, `Get_Subscription_Expiry_Report`, `Get_Subscription_Retention_Rate_Report`, `Get_Subscriptions_Dunning_Report`, `Get_Subscriptions_Report`, `Get_Timesheet_Details_Report`, `Get_Trial_Conversion_Report`, `Get_Upcoming_Renewal_Details_Report`, `Get_Usage_Record_Details_Report`, `Get_a_Credit_Note`, `Get_a_Customer`, `Get_a_Project`, `Get_a_Subscription`, `Get_an_Invoice`, `Get_an_Organization`, `List_all_Addons`, `List_all_Comments_of_a_Quote`, `List_all_Expenses`, `List_all_Invoices`, `List_all_Invoices_of_a_Project`, `List_all_Items`, `List_all_Organizations`, `List_all_Payments`, `List_all_Plans`, `List_all_Products`, `List_all_Projects`, `List_all_Quotes`, `List_all_Subscriptions`, `List_all_Time_Entries`, `Search_Customers`, `Search_Error_Categories`
- **Write (after approval):** `Create_a_Hosted_Page_to_Update_Card`, `Email_a_Quote`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`billing-skills`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
