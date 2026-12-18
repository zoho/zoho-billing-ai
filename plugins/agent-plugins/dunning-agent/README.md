# Dunning Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`failed-payments`](../zoho-billing/skills/failed-payments/SKILL.md) skill covers everything this agent does. Don't install both, or Claude answers every request twice.

Work the subscriptions failing payment now in Zoho Billing: scores the dunning cohort by revenue at risk, groups it by gateway error code and proposes an action per subscription for your approval. To prevent future failures, use payment-intelligence-agent.

| Skill | Role |
|---|---|
| `dunning-orchestrator` | entry point |
| `dunning-action-planner` | internal step |
| `dunning-cohort-builder` | internal step |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall dunning-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `Get_Subscriptions_Dunning_Report`, `List_all_Organizations`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`dunning-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
