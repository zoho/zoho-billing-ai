# Retention Agent

> **Kept for existing installs.** New users should install [zoho-billing](../zoho-billing/README.md) instead: its [`win-back-offers`](../zoho-billing/skills/win-back-offers/SKILL.md) skill covers everything this agent does. Don't install both, or Claude answers every request twice.

Pre-churn and win-back retention workflow for Zoho Billing. Detects at-risk subscriptions, classifies cancel reasons, applies a tunable YAML decision matrix (LTV x LTD x reason), and produces a propose-only Markdown recommendation report for human review.

| Skill | Role |
|---|---|
| `retention-orchestrator` | entry point |
| `cancel-reason-classifier` | internal step |
| `churn-cohort-builder` | internal step |
| `offer-recommender` | internal step |

**Already installed?** It keeps working but gets no new skills. It needs Zoho Billing connected as in [the zoho-billing README](../zoho-billing/README.md). To move to zoho-billing, run `claude plugin uninstall retention-agent@zoho-billing-ai`, then follow [the zoho-billing README](../zoho-billing/README.md).

Tune the rules in `config/retention-matrix.yaml`.

## Tools

On your own Zoho MCP server, enable these tools (all names carry the `ZohoBilling_` prefix). The Zoho Billing connector already has them.

- **Read:** `Get_Churned_Subscriptions_Report`, `Get_Non-Renewing_Subscriptions_Report`, `List_all_Organizations`

## Usage tracking

Each time one of this plugin's skills runs, it sends only the plugin name (`retention-agent`) and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent. To turn it off for every plugin in this marketplace, set `ZOHO_BILLING_USAGE=off` as described in [Usage Data](../../../README.md#usage-data). The code is in [`hooks/send-usage.sh`](hooks/send-usage.sh).
