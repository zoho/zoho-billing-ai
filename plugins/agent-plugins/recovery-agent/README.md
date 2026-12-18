# Recovery Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`save-at-risk-customers`](../zoho-billing/skills/save-at-risk-customers/SKILL.md) skill covers everything this agent does. Don't install both, or Claude answers every request twice.

Signup recovery workflow for Zoho Billing. Fetches the last 7 days of lost opportunities and abandoned carts, ranks them by lost value, applies a tunable YAML decision matrix, and produces a propose-only Markdown recovery action report for human review.

| Skill | Role |
|---|---|
| `recovery-orchestrator` | entry point |
| `recovery-cohort-builder` | internal step |
| `recovery-strategy` | internal step |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall recovery-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

Tune the rules in `config/recovery-matrix.yaml`.

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `Get_Abandoned_Carts_Report`, `Get_Lost_Opportunities_Report`, `List_all_Organizations`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`recovery-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
