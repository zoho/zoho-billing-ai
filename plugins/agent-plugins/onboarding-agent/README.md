# Onboarding Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`onboarding-guide`](../zoho-billing/skills/onboarding-guide/SKILL.md) skill covers everything this agent does. Don't install both, or Claude answers every request twice.

Onboarding for Zoho Billing: interviews the business owner, reads their website or a template for their business type, proposes one setup plan of products, plans, add-ons or items, creates it after approval, then lists the settings to finish and the features that fit.

| Skill | Role |
|---|---|
| `onboarding-orchestrator` | entry point |
| `catalog-setup` | internal step |
| `feature-advisor` | can run on its own |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall onboarding-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `List_all_Organizations`, `Get_an_Organization`, `List_all_Products`, `List_all_Plans`, `List_all_Addons`, `List_all_Items`
- **Write (after approval):** `Create_a_Product`, `Create_a_Plan`, `Create_an_Addon`, `Create_an_Item`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`onboarding-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
