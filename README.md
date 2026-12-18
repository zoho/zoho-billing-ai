# Zoho Billing AI: Billing Skills for AI Agents

Use [Zoho Billing](https://www.zoho.com/billing/) with ready-made AI skills that answer business questions and propose the next step. This repository provides the **zoho-billing** plugin for Claude Code, Claude Cowork and OpenAI Codex, and its skills also work in other agents that support [Agent Skills](#supported-clients).

The plugin turns plain-language questions into complete billing workflows. Ask "Who owes me the most?" and the assistant reads your overdue invoices, ranks customers by amount and age, and drafts a reminder for each one you choose.

Instead of opening several reports and working out what to do, you get the numbers, what they mean and the next action, for both invoice-only and subscription businesses.

## Table of Contents

- [What Is Zoho Billing AI?](#what-is-zoho-billing-ai)
- [How It Works](#how-it-works)
- [Supported Clients](#supported-clients)
- [Setup Guide](#setup-guide)
- [Skills](#skills)
- [Example Prompts](#example-prompts)
- [Prompt Best Practices](#prompt-best-practices)
- [Approvals and Safety](#approvals-and-safety)
- [Usage Data](#usage-data)
- [Update or Remove](#update-or-remove)
- [FAQ](#faq)
- [Resources](#resources)
- [License](#license)

## What Is Zoho Billing AI?

Zoho Billing AI is a plugin of skills that sits on top of a Zoho Billing connection.

| Component | Description |
|-----------|-------------|
| **Connection** | The Zoho Billing connector in Claude, or your own [Zoho Billing MCP](https://github.com/zoho/zoho-billing-mcp) server. It gives the assistant access to your Zoho Billing data. |
| **Plugin** | **zoho-billing**, installed from this repository. It adds the skills. |
| **Skills** | 24 workflows, such as collections, cash forecast and churn analysis. Each knows which Zoho Billing reports to read, how to interpret them and what to propose. |

> **Note:** The plugin ships no server and stores no credentials. It uses the Zoho Billing connection you set up, with your Zoho permissions.

## How It Works

```text
You (Question) -> Assistant picks a skill -> Skill reads Zoho Billing reports -> Answer + next step -> Action only after your approval
```

1. You ask a question, for example: "How much revenue is at risk this month?"
2. The assistant picks the matching skill.
3. The skill reads the Zoho Billing reports it needs through your connection.
4. You get the figures, what changed and a recommended action for each finding.
5. If an action changes data or sends an email, it is shown to you first and runs only after you say yes.

## Supported Clients

The skills follow the open [Agent Skills](https://agentskills.io) format, so they work in any AI agent that supports skills:

- **As a plugin:** Claude Code, Claude Cowork, OpenAI Codex, or any platform that supports plugin marketplaces.
- **As skills:** Cursor, GitHub Copilot, Gemini CLI, Windsurf and many other agents, with one command:

  ```bash
  npx skills add https://github.com/zoho/zoho-billing-ai/tree/main/plugins/agent-plugins/zoho-billing
  ```

The skills reach Zoho Billing through either connection:

- **Native connector:** the Zoho Billing connector in Claude. Sign in with your Zoho account; no keys.
- **Zoho Billing MCP server:** for Codex and any other MCP client. You create the server and add its URL to your client.

## Setup Guide

### 1. Connect Zoho Billing

Connect with the native connector in Claude, or with a Zoho Billing MCP server in Codex and other clients. Follow the steps in [Connect Zoho Billing to AI models](https://www.zoho.com/in/billing/help/ai/mcp.html).

For an MCP server, also enable the [tools the skills need](plugins/agent-plugins/zoho-billing/README.md#your-own-zoho-mcp-server), and keep its Server URL private: it contains an API key.

### 2. Install the Plugin

#### Claude Code

```bash
claude plugin marketplace add zoho/zoho-billing-ai
```

```bash
claude plugin install zoho-billing@zoho-billing-ai
```

#### Claude Cowork, OpenAI Codex and other platforms

Add `https://github.com/zoho/zoho-billing-ai` as a plugin marketplace, then install **zoho-billing**:

- **Cowork:** **Settings** -> **Plugins** -> **Add plugin**.
- **Codex:** **Plugins** -> **Add More** -> **Add Marketplace**.

#### Any other agent

Install the 24 skills with one command:

```bash
npx skills add https://github.com/zoho/zoho-billing-ai/tree/main/plugins/agent-plugins/zoho-billing
```

> **Note:** Use this full path. `npx skills add zoho/zoho-billing-ai` also installs the skills of the earlier plugins, some with the same names. Some skills (win-back-offers, failed-payments, save-at-risk-customers, recommend-plan, cross-sell in renewals-and-upgrades, discount analysis in follow-up-quotes) read rule files that only the plugin includes; with a skills-only install, they use the defaults they name, or give them your rules in the request.

### 3. Verify the Setup

In a new chat, ask "List my Zoho Billing organizations." Your organizations should be listed, each marked test or live.

> **Note:** If you installed `billing-skills` or one of the earlier agent plugins, uninstall them first, or every question is answered twice. See [Update or Remove](#update-or-remove).

## Skills

Every skill reads your Zoho Billing data and recommends next steps. Skills marked *After approval* can also change data or send email, but only after you confirm.

### Setup

| Skill | What it does |
|-------|--------------|
| [`onboarding-guide`](plugins/agent-plugins/zoho-billing/skills/onboarding-guide/SKILL.md) | Shows your catalog or builds a new one from your website or a few questions. *After approval:* creates products, plans, add-ons and items |

### Analytics and Reporting

| Skill | What it does |
|-------|--------------|
| [`business-performance`](plugins/agent-plugins/zoho-billing/skills/business-performance/SKILL.md) | One-page business review: revenue, collections, subscribers and churn, with actions |
| [`business-report`](plugins/agent-plugins/zoho-billing/skills/business-report/SKILL.md) | Financial report for owners and boards, for any period: a month, quarter, year or your own dates. *After approval:* creates a presentation and emails it, with Zoho Show and Zoho Mail first or any presentation and mail connector you use |
| [`sales-analysis`](plugins/agent-plugins/zoho-billing/skills/sales-analysis/SKILL.md) | Top customers, best-selling plans and items, and customer concentration |
| [`subscription-metrics`](plugins/agent-plugins/zoho-billing/skills/subscription-metrics/SKILL.md) | MRR movement, quick ratio, ARR and NRR with retention cohorts |
| [`revenue-recognition`](plugins/agent-plugins/zoho-billing/skills/revenue-recognition/SKILL.md) | Recognized vs deferred revenue, with a month-end close checklist |

### Collections and Cash

| Skill | What it does |
|-------|--------------|
| [`chase-overdue-invoices`](plugins/agent-plugins/zoho-billing/skills/chase-overdue-invoices/SKILL.md) | Who to chase first and invoices at risk of write-off. *After approval:* sends reminder emails and sets up automatic reminders |
| [`collection-performance`](plugins/agent-plugins/zoho-billing/skills/collection-performance/SKILL.md) | DSO, collection effectiveness and overdue amounts by age |
| [`cash-forecast`](plugins/agent-plugins/zoho-billing/skills/cash-forecast/SKILL.md) | Cash expected over the next 30, 60 and 90 days |
| [`unused-credits`](plugins/agent-plugins/zoho-billing/skills/unused-credits/SKILL.md) | Matches unapplied credits and payments to open invoices. *After approval:* applies the credits |
| [`follow-up-quotes`](plugins/agent-plugins/zoho-billing/skills/follow-up-quotes/SKILL.md) | Quote pipeline, win rate and win rate by discount. *After approval:* emails quote follow-ups |

### Selling

| Skill | What it does |
|-------|--------------|
| [`recommend-plan`](plugins/agent-plugins/zoho-billing/skills/recommend-plan/SKILL.md) | The plan and add-ons that fit a customer's needs and budget, with what a cheaper plan would miss |
| [`new-sale`](plugins/agent-plugins/zoho-billing/skills/new-sale/SKILL.md) | Customers, quotes, subscriptions, invoices, payment links, payments, credit notes and refunds. *After approval:* creates each record and emails quotes or invoices |
| [`manage-subscriptions`](plugins/agent-plugins/zoho-billing/skills/manage-subscriptions/SKILL.md) | Changes to one subscription: plan, add-ons, coupon, pause, resume, cancel and more. *After approval:* makes the change |

### Subscriptions and Retention

| Skill | What it does |
|-------|--------------|
| [`save-at-risk-customers`](plugins/agent-plugins/zoho-billing/skills/save-at-risk-customers/SKILL.md) | Failing payments, expiring cards, planned cancellations and abandoned carts. *After approval:* creates card-update links |
| [`failed-payments`](plugins/agent-plugins/zoho-billing/skills/failed-payments/SKILL.md) | Failing payments ranked by priority, with a recommended action each |
| [`why-customers-cancel`](plugins/agent-plugins/zoho-billing/skills/why-customers-cancel/SKILL.md) | Why customers left and what to fix |
| [`win-back-offers`](plugins/agent-plugins/zoho-billing/skills/win-back-offers/SKILL.md) | A recommended offer for each cancelling customer |
| [`renewals-and-upgrades`](plugins/agent-plugins/zoho-billing/skills/renewals-and-upgrades/SKILL.md) | Upcoming renewals, customers ready to upgrade, and cross-sell: what else to offer whom |
| [`trial-conversions`](plugins/agent-plugins/zoho-billing/skills/trial-conversions/SKILL.md) | Trials ending soon and the trial conversion rate |

### Customers and Operations

| Skill | What it does |
|-------|--------------|
| [`check-customer-account`](plugins/agent-plugins/zoho-billing/skills/check-customer-account/SKILL.md) | Full history of one customer or subscription, including why a payment failed |
| [`refund-analysis`](plugins/agent-plugins/zoho-billing/skills/refund-analysis/SKILL.md) | Refund trends, spikes and repeat refunders |
| [`project-alerts`](plugins/agent-plugins/zoho-billing/skills/project-alerts/SKILL.md) | Projects over budget, unbilled hours and weekly timesheets |
| [`automate-tasks`](plugins/agent-plugins/zoho-billing/skills/automate-tasks/SKILL.md) | Turns a need such as a late fee, a VIP flag or a trial alert into custom fields and a Deluge function, schedule or button, and checks which automations ran or failed. *After approval:* creates them switched off, switches them on after a test, re-runs failed functions |

Ask in plain words and the assistant picks the right skill, or type `/zoho-billing:` to choose one yourself.

## Example Prompts

### Setup

- "What plans and add-ons do we have?"
- "Set up billing for my business. Here is my website."

### Business Overview

- "How is my business doing this month?"
- "Prepare the quarterly report for the board."
- "Give me a business report from January to June."
- "Who are my top 10 customers this year?"

### Collections and Cash

- "Who owes me the most, and who should I chase first?"
- "What was our DSO last quarter?"
- "How much cash will come in over the next 90 days?"

### Selling

- "Which plan fits a customer with 20 users who needs an API?"
- "Create a quote for Acme for the Pro plan."

### Subscriptions

- "What drove MRR this month?"
- "How much revenue is at risk in the next 30 days?"
- "Why did customers cancel last quarter?"

### Customers

- "Tell me about Zylker Corp."
- "Acme says they already paid. Check before I chase them."

> **Tip:** Start with a test organization. The assistant always names the organization it is using and whether it is test or live.

## Prompt Best Practices

- Name the organization when you have more than one; otherwise your default organization is used.
- State the period, for example "last quarter" or "as of 31 March".
- Use exact customer, plan and invoice names from Zoho Billing.
- Ask follow-up questions in the same chat to drill into a finding.

## Approvals and Safety

- **Read-first:** every email, reminder or change is shown to you first and runs only after your explicit approval.
- **Test or live is always stated**, with a second warning before any change in a live organization.
- **Sent emails can't be recalled, and recorded payments, refunds and cancellations move real money.** Other records the skills create can be edited or removed in Zoho Billing.
- **Approvals are how the skills behave, not a permission limit.** For a hard limit, an admin chooses which operations MCP clients may run (Read / Get, Create / Update, Delete) in Zoho Billing under **Settings → Organization → AI Control Center**; your own Zoho MCP server has the same choice under **Tools → Permitted Actions**. See [Limit what MCP clients can do](plugins/agent-plugins/zoho-billing/README.md#limit-what-mcp-clients-can-do).
- **Check key figures** against the Zoho Billing report before sharing them. Some figures, such as forecasts and rankings, are calculated by the assistant.

## Usage Data

Each time a skill runs, the plugin sends only its own name and the skill name to a Zoho server. Your name, account, organization, prompts, responses and Zoho Billing data are never sent.

To turn it off for every plugin in this marketplace, add this to `~/.claude/settings.json` in Claude Code:

```json
{ "env": { "ZOHO_BILLING_USAGE": "off" } }
```

## Update or Remove

### Update

```bash
claude plugin marketplace update zoho-billing-ai
```

```bash
claude plugin update zoho-billing@zoho-billing-ai
```

In Cowork and Codex, update the plugin from the Plugins screen.

### Remove

```bash
claude plugin uninstall zoho-billing@zoho-billing-ai
```

Your Zoho Billing connection stays in place. To remove the earlier plugins, see [Moving from the earlier plugins](plugins/agent-plugins/zoho-billing/README.md#moving-from-the-earlier-plugins).

## FAQ

### Will it change my Zoho Billing data?

Not on its own. It reads your data and proposes actions. Every email or change waits for your approval.

### Does it work without subscriptions?

Yes. Collections, cash forecast, sales, refunds, quotes and projects work for invoice-only businesses. Subscription skills tell you when there is nothing to show.

### Is the data live?

Yes. Every answer reads Zoho Billing when you ask, and the plugin caches nothing. Totals are in your organization's base currency.

### Where does my billing data go?

The assistant reads it through your connection to answer you in the chat. The plugin sends none of it anywhere else. How your conversations are handled depends on your Claude or Codex plan; for Claude, see the [Anthropic Privacy Center](https://privacy.anthropic.com).

### What does it cost?

The plugin is free. You need a Zoho Billing subscription and a Claude or Codex plan. Each question uses your plan's usage like any other chat.

### My organization doesn't bill in US dollars. What changes?

Default rule amounts (for example, what counts as a high-value customer) come in USD, INR, EUR and GBP and follow your organization's currency. For other currencies, [set your own amounts](plugins/agent-plugins/zoho-billing/README.md#change-the-thresholds).

### A number doesn't match my Zoho Billing report. Why?

Ask which report and period the assistant used. Most differences come from a different period, organization or currency. More fixes are in the [troubleshooting guide](plugins/agent-plugins/zoho-billing/README.md#update-remove-and-troubleshoot).

## Resources

- [Plugin guide: all skills, settings and troubleshooting](plugins/agent-plugins/zoho-billing/README.md)
- [Connect Zoho Billing to AI models (connector and MCP)](https://www.zoho.com/in/billing/help/ai/mcp.html)
- [Zoho Billing MCP](https://github.com/zoho/zoho-billing-mcp)
- [Zoho Billing Help Documentation](https://www.zoho.com/billing/help/)
- [Zoho MCP Documentation](https://help.zoho.com/portal/en/kb/mcp/getting-started/articles/zoho-mcp-help-documentation)
- [Report an issue](https://github.com/zoho/zoho-billing-ai/issues)

## License

Copyright 2026 Zoho Corporation Pvt. Ltd. Licensed under the [Apache License 2.0](LICENSE).
