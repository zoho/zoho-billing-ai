---
name: dunning-orchestrator
description: >-
  Subscriptions failing payment now: scores each, ranks P0-P3, groups by error code and
  proposes one action each. Use for "dunning report", "which subscriptions are in
  dunning", "prioritise dunning". Propose-only. Not for preventing failures (use
  payment-intelligence-agent) or one customer's failure (use
  /billing-skills:payment-failure-diagnosis).
---

# Dunning Orchestrator

**Running steps**: run each step that names another skill as that skill, with the Skill tool and its full name (`dunning-agent:dunning-action-planner`, `dunning-agent:dunning-cohort-builder`), not by reading its file or doing its work here.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 1 |

The dunning report is read only by dunning-cohort-builder; do not call it here.

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Steps

1. **Organization**: call `ZohoBilling_List_all_Organizations` (no arguments) unless the user gave an id; use the named org, else `is_default_org: true`; state its name and `mode` (test/live) in one line. Period: `RetryDate.ThisMonth` unless the user names another.
2. Run **dunning-cohort-builder** with that org and period. Empty cohort → "No subscriptions in dunning for <period>." and stop.
3. Run **dunning-action-planner** on the cohort.
4. Render the report below from their outputs only.

## Report

```markdown
# Dunning Action Report — <org> · <period> · <today>
```

1. **Summary** table: subscriptions in dunning · amount at risk · P0/P1/P2/P3 · high-value at risk · P0 ∩ high-value · needs escalation · auto-recoverable (count and amount) · dominant error code (%). Then 2–3 sentences on the strongest signal.
2. **Error-code segments** (from the planner).
3. **Action list** (from the planner; all rows; past 50 rows suggest filtering by tier or error code).
4. **Playbooks in play**: one line per error code present — root cause · owner · primary → secondary · retry delay · escalate threshold · message.
5. **Next steps** for review: Today (P0) · within 48 h (P1) · within 5 business days (P2) · monitor (P3, count only unless ≤ 5). Per action group: action, subscriptions, amount.
6. Footer: "Score = 35% amount · 30% LTV · 20% lifetime · 15% retries."

## Propose-only

Never retries payments, cancels or changes subscriptions, sends emails or applies discounts. Every action needs explicit human approval and is done in Zoho Billing by a person.
