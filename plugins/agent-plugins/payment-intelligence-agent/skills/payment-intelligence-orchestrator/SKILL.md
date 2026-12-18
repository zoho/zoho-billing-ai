---
name: payment-intelligence-orchestrator
description: >-
  Prevent payment failures: cards expired or expiring before renewal and failure
  patterns by gateway and error, with prevention actions from the decision matrix. Use
  for "why do payments keep failing", "failure trends by gateway", "prevent failed
  renewals". Propose-only. Not for failures happening now (use dunning-agent).
---

# Payment Intelligence Orchestrator

**Running steps**: run each step that names another skill as that skill, with the Skill tool and its full name (`payment-intelligence-agent:card-expiry-detector`, `payment-intelligence-agent:payment-failure-analyzer`), not by reading its file or doing its work here.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |

Card and failure reports are read only by the helpers below; do not call them here.

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Steps

1. **Organization**: call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. Keep `currency_code`. Period for failures: last 30 days unless the user names one.
2. Run the helpers with that org (side by side; reuse output already in this conversation). Run only the one the user asked about if the request is narrower:
   - **card-expiry-detector** → cards by segment.
   - **payment-failure-analyzer** → failure types, gateways, trend, systemic flags.
3. Read `config/decision-matrix.yaml` (never hardcode its values):
   - Card rows: `prevention_matrix.card_expiry.<segment>` → action and message template; high-value rows also get `personal_outreach`.
   - Failure patterns that are systemic or increasing: `prevention_matrix.failure_patterns.actions.<failure_type>` → action. Stable, non-systemic types: no action, list only.
   - `prevention_matrix.actions.<action>` → description and urgency.

## Report

```markdown
# Payment Prevention Report — <org> · <today>
```

1. **Summary**: cards expired / failing at next renewal / expiring (count, renewal amount); failures in period with trend; systemic patterns.
2. **Card actions** (by urgency, then amount): Subscription · Customer · Card `•••• <last4>` · Expiry · Next renewal · Amount · Segment · Action.
3. **Failure patterns**: per failure type and per gateway from the analyzer, with the prevention action and why (share, customers, trend).
4. **Next steps** for review, grouped by action: what, how many, amount.

Close with: "Subscriptions already failing payment are covered by dunning-agent."

## Propose-only

Recommendations only; every action needs explicit human approval and is done in Zoho Billing by a person. Never emails customers, changes settings, cards or subscriptions.
