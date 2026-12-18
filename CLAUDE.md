# zoho-billing-ai

Zoho Billing skills for AI agents, shipped as plugins for Claude and Codex. Users install only the plugins; this file is for people and agents changing them.

## Layout

- `.claude-plugin/marketplace.json` (Claude) and `.agents/plugins/marketplace.json` (Codex) list the plugins.
- `plugins/agent-plugins/zoho-billing/` is the plugin to work in: `skills/`, `config/*.yaml`, `hooks/`, and its `README.md`, which is the user guide (setup, skills, safety, own MCP server, troubleshooting).
- `billing-skills` and the `*-agent` plugins are frozen: kept for existing installs, no new skills or changes. The exceptions are their usage hook (`hooks/`), a copy of zoho-billing's with the plugin's own name, used to decide which to retire, and the **Running steps** line in each orchestrator, which names its steps by full skill name so each step is counted.

## Rules that always apply

- New skills go in `plugins/agent-plugins/zoho-billing/skills/<name>/SKILL.md`, with long playbooks in `references/`. Start by copying a similar skill: `check-customer-account` (read-only) or `follow-up-quotes` (writes after approval).
- One owner per user request: each description ends with "Not for … (use …)" naming the neighbour, and the neighbour's line is updated too. Descriptions use `>-` block style, at most 60 words (25 for internal helpers marked `user-invocable: false`). Keep SKILL.md under about 2,000 words.
- Skills name exact, case-sensitive `ZohoBilling_<Name>` tools in a **Tools** table (each marked Read or Write), give tested `arguments` JSON, and carry the **Calling Zoho Billing** block below word for word. Use a new tool only after confirming it exists on the Zoho Billing connector.
- Read-first: every email, change or write is shown first and runs only after the user's explicit yes. *Propose-only* skills list actions for a person; *read-only* skills never change anything.
- Thresholds live in `config/*.yaml`; skills read them and never hardcode them.
- Connector access is OAuth: never ask for, store or document API keys, organization IDs or tokens.
- Test reads on a test organization only; never run write tools to test. Note Zoho Billing workarounds next to the call with the date tested ("tested live 2026-12").
- Keep `.claude-plugin/plugin.json` and `.codex-plugin/plugin.json` in sync.
- Release: any skill, hook or config change bumps `version` (semantic versioning) in all four files: both marketplace files and the plugin's two `plugin.json` files. Users get updates only when the version changes. Doc-only changes need no bump.
- If you change the skill list or a skill's tools, update the skills table and the tools list in the plugin README by hand.

## Trying a change

```bash
claude --plugin-dir plugins/agent-plugins/zoho-billing
```

```bash
claude plugin validate . && claude plugin validate plugins/agent-plugins/zoho-billing
```

## Where the organization ID goes

`<id>` is filled in at runtime from `List_all_Organizations`; never write a real one.

| Tool | Organization ID goes in |
|---|---|
| Reports (`Get_…_Report`) | `"query_params": {"organization_id": "<id>"}` |
| List, get, create and email tools | `"headers": {"X-com-zoho-subscriptions-organizationid": "<id>"}` |
| `Get_an_Organization` | `"path_variables": {"organization_id": "<id>"}` |

## The Calling Zoho Billing block

Each skill that calls Zoho Billing carries this section, word for word:

```markdown
## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.
```
