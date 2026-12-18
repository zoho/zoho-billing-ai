# Payment Intelligence Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`save-at-risk-customers`](../zoho-billing/skills/save-at-risk-customers/SKILL.md) and [`failed-payments`](../zoho-billing/skills/failed-payments/SKILL.md) skills cover everything this agent does. Don't install both, or Claude answers every request twice.

Prevent failed payments in Zoho Billing: finds cards that have expired or will expire before renewal and patterns in payment failures by gateway and error, then proposes prevention actions for your approval. For subscriptions failing now, use dunning-agent.

| Skill | Role |
|---|---|
| `payment-intelligence-orchestrator` | entry point |
| `card-expiry-detector` | internal step |
| `payment-failure-analyzer` | internal step |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall payment-intelligence-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

Tune the rules in `config/decision-matrix.yaml`.

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `List_all_Organizations`, `Get_Card_Expiry_Report`, `Get_Payment_Failures_Report`, `Get_Payment_Failures_Summary_Report`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`payment-intelligence-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
