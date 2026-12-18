---
name: automate-tasks
description: >-
  Automate tasks in Zoho Billing: turn a need ("add a late fee", "flag VIP customers")
  into custom fields, Deluge functions, schedules or buttons, created after approval
  and tested; check what ran or failed, and re-run or switch it. Use for "automate X",
  "did my workflows run", "failed custom functions". Not for payment reminders (use
  chase-overdue-invoices) or feature questions (use onboarding-guide).
argument-hint: "[organization] [what should happen automatically, and when | check runs]"
---

# Automate Tasks

Two jobs, one skill: **build** an automation from a business need (the fields it needs, the Deluge script and the trigger that runs it), and **check** the automations that already run (what ran, skipped, failed or is due, with a fix). Everything is shown first; nothing is created, re-run or switched until the user says yes, and nothing new goes live until it has been tested on one record.

**Which job**: "did my workflow run", "failed functions", "run the scheduler now", "turn off <name>" → Step 1, then [check-runs.md](references/check-runs.md). Anything that asks for something to happen automatically → Steps 1–8.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_List_all_Custom_Fields` | Read | 3 |
| `ZohoBilling_List_all_Custom_Functions` | Read | 3, 6, check |
| `ZohoBilling_List_all_Custom_Schedulers` | Read | 3, 6, check |
| `ZohoBilling_List_all_Custom_Buttons` | Read | 3 |
| `ZohoBilling_List_all_Email_Alerts` | Read | 2, check |
| `ZohoBilling_Get_Workflow_Logs_Report` | Read | Check |
| `ZohoBilling_Get_Upcoming_Workflows_Report` | Read | Check |
| `ZohoBilling_List_all_Email_Alert_Execution_History` | Read | Check |
| `ZohoBilling_List_all_Custom_Function_Execution_History` | Read | 7, check |
| `ZohoBilling_List_all_Custom_Scheduler_Execution_History` | Read | 7, check |
| `ZohoBilling_Create_a_Custom_Field` | **Write, after approval** | 6 |
| `ZohoBilling_Create_a_Custom_Function` | **Write, after approval** (function and its trigger) | 6 |
| `ZohoBilling_Create_a_Custom_Scheduler` | **Write, after approval** | 6 |
| `ZohoBilling_Create_a_Custom_Button` | **Write, after approval** | 6 |
| `ZohoBilling_Mark_a_Custom_Function_as_Inactive` / `ZohoBilling_Mark_a_Custom_Function_as_Active` | **Write, after approval** | 6, 8, check |
| `ZohoBilling_Mark_a_Custom_Scheduler_as_Inactive` / `ZohoBilling_Mark_a_Custom_Scheduler_as_Active` | **Write, after approval** | 6, 8, check |
| `ZohoBilling_Mark_an_Email_Alert_as_Inactive` / `ZohoBilling_Mark_an_Email_Alert_as_Active` | **Write, after approval** | Check |
| `ZohoBilling_Re-execute_a_Failed_Custom_Function` / `ZohoBilling_Re-execute_Multiple_Failed_Custom_Functions` | **Write, after approval** | Check |
| `ZohoBilling_Run_a_Custom_Scheduler_Now` | **Write, after approval** | Check |
| `ZohoBilling_Update_a_Custom_Function` | **Write, after approval** | 7 (fix after a failed test) |
| `ZohoBilling_Update_a_Custom_Scheduler` | **Write, after approval** | 7 (fix after a failed test) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

These tools put the organization in `"query_params": {"organization_id": "<org>"}`, never in headers. Before writing any script, read [deluge-rules.md](references/deluge-rules.md); for a common need, start from [recipes.md](references/recipes.md).

**Steps 1–5 only read and design. Step 6 creates, only after an explicit yes, and leaves functions and schedules switched off. Step 8 switches them on, only after a passing test and a second yes.** Never deletes or edits an automation it did not create in this conversation, never changes records while designing, and never puts a password, token, API key or webhook secret in a script.

**Open** (build): "Let's work out what should happen and when. I'll show you the design and the script before anything is created." (check): "Here's how your automations ran. Nothing is re-run until you approve it." **Close** with what exists now and what is not done (e.g. "The function is created but off. Run it once on a test invoice, then say **'check the test'**.").

## Workflow

### 1. Organization

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `mode` (test/live); say which organization and mode in one line. Prefer building on a test organization first; on a live one, say so in Step 5.

### 2. The need

Restate it as four lines and confirm only what is unclear (one question, all gaps together):

- **When**: an event (a subscription is cancelled, an invoice is created), a date (3 days before a trial ends, 7 days after an invoice is due), a schedule (every Monday 9:00), or a person's click.
- **Which records**: all, or only some (plan, amount, country, status). An amount filter follows **Amounts** in deluge-rules.md.
- **What happens**: update a field, add a charge, add a note, change a status, email someone, call another app.
- **Done means**: what the user will see when it worked.

**Built in first.** If Zoho Billing already does it without a script, say so and stop there: payment reminders and overdue emails (**chase-overdue-invoices**), retrying failed cards (dunning settings, **failed-payments**), emailing on a standard event (email alerts: check `ZohoBilling_List_all_Email_Alerts` with `{"query_params": {"organization_id": "<org>", "action": "alert", "filter_by": "Entity.All", "page": 1, "per_page": 200}}` for one that exists), changing one subscription now (**manage-subscriptions**).

### 3. What exists already (in parallel)

Read only the lists for the pieces the need will use (Step 4 table): custom fields only if a value must be stored, functions for an event or date trigger, schedules for a timetable, buttons for a click. A schedule that only reads and emails needs `List_all_Custom_Schedulers` alone.

- `ZohoBilling_List_all_Custom_Fields` with `{"query_params": {"organization_id": "<org>", "entity": "<entity>", "filter_custom_fields": true}}` for each entity involved (subscriptions use `"invoice"`; plans and add-ons use `"item"`).
- `ZohoBilling_List_all_Custom_Functions` with `{"query_params": {"organization_id": "<org>", "filter_by": "Entity.All", "page": 1, "per_page": 200}}`. It returns every workflow rule: keep those with `action_type` `customfunction` (tested live 2026-12).
- `ZohoBilling_List_all_Custom_Schedulers` and `ZohoBilling_List_all_Custom_Buttons` with `{"query_params": {"organization_id": "<org>", "page": 1, "per_page": 200}}`.

Reuse a field that already holds the value; never create a second field with the same meaning. An existing function or schedule that does the same thing → show it and ask before building another. A call refused as not available → "Custom functions are not available on this organization's plan" and stop.

### 4. Design

Pick the fewest pieces that do the job:

| Need | Piece |
|---|---|
| Remember a new fact on a record (VIP, region, contract end) | Custom field |
| React when something happens to a record | Function with an event or create/edit trigger |
| Act a number of days before or after a date on a record | Function with a date trigger (`rule_type` `once`) |
| Go through many records on a timetable | Schedule |
| Let a person run it from a record | Button |

Then write the script by [deluge-rules.md](references/deluge-rules.md): one header comment (trigger, what it does, connection and scopes), read inputs from the record map, one call per action with an error check, and `info` lines for the log. Fill every name from Steps 1–3; never invent a field `api_name`, plan code or email address.

### 5. Show the design

> **<need in five words>** (<organization>, <mode>)
> When: <trigger in words> · Records: <filter or "all"> · Does: <actions>

Then numbered: each piece to create with its key settings (field label and type; function entity, trigger and filter; schedule timing; button place). Then the full script in a `deluge` code block. Then:

- **You set up first**: a Zoho Billing connection in Settings → Developer Data → Connections **of this organization** (connections belong to one organization), scopes `<scopes>` (from the rules file). Ask for its exact link name in the same question as the approval, and put that name in the script; never assume `zoho_billing`. Zoho refuses the script when the name does not exist there.
- **Limits**: functions per day are limited (Usage Stats on the Workflow Rules page); each API call in a script counts against the external-call limit; one schedule run reads at most the pages the script loops over; things the script cannot do.
- **Live organization**: "<organization> is live: once switched on, this changes real records."

> **Create these, switched off?** `yes` · `change it` · `no`

### 6. Create (after yes)

In order, one call at a time, reading each reply: custom fields → function or schedule → button. Then switch the new function or schedule off at once with its Mark-as-Inactive tool (`{"path_variables": {"workflow_id": "<id>"}, "query_params": {"organization_id": "<org>"}}`; schedules take `"customscheduler_id"`). Take IDs from the create reply; if missing, find the new item by name in the Step 3 list call. Report each piece as created, with its name and ID.

JSON for every create, switch and update call: [create-json.md](references/create-json.md).

Before the first create call, check the script against **Save checks** in [deluge-rules.md](references/deluge-rules.md). Zoho refuses a script with a parse or connection error → match the message in that table, fix the script, show the changed lines and ask once (`yes` · `no`); never send the same script again. Any other failure → stop, report what was created and what was not, show Zoho's message, no retry without a new yes. Offer to switch off or remove what was created, only on request.

### 7. Test on one record

Ask the user to run it once on a test record in Zoho Billing: open the function or schedule, **Save and Execute** (functions ask for a record ID), or click the button on a test record. Then read the result:

- Function: `ZohoBilling_List_all_Custom_Function_Execution_History` with `{"query_params": {"organization_id": "<org>", "from_date": "<today>", "to_date": "<today>", "sort_column": "history_time", "page": 1, "per_page": 25}}`.
- Schedule: `ZohoBilling_List_all_Custom_Scheduler_Execution_History` with `{"query_params": {"organization_id": "<org>", "from_date": "<today>", "to_date": "<today>", "page": 1, "per_page": 25}}`. Runs started with Save and Execute are not logged; then ask what the Execution Result showed. Keep only today's rows by `history_time`: Zoho ignores the date filters (tested live 2026-12).

Show the outcome and the `info` lines. Failed → explain the error from the log, fix the script, show the change, and after a yes call `ZohoBilling_Update_a_Custom_Function` with `{"path_variables": {"workflow_id": "<id>"}, "query_params": {"organization_id": "<org>"}, "body": {<the Step 6 body with the fixed script>}}`; then test again. A schedule: `ZohoBilling_Update_a_Custom_Scheduler` with `{"path_variables": {"customscheduler_id": "<id>"}, "query_params": {"organization_id": "<org>"}, "body": {<the Step 6 body with the fixed script>}}` (the whole body: name, start date, time, repetition and script).

### 8. Switch on (after a passing test and a yes)

> **The test passed. Switch <name> on?** `yes` · `not yet`

Mark-as-Active with the same JSON as Step 6. Close with how to watch it: "Ask **'did my workflows run'** any time to see its runs and failures."

## Rules

- Only Zoho Billing data and documentation; every Deluge statement follows [deluge-rules.md](references/deluge-rules.md); when unsure of a syntax, say "check in the Deluge editor" instead of guessing.
- One automation per run; a need with several automations → build them one at a time.
- Never automate deleting records, refunds or mass cancellations; propose a report or a person-run button instead.
- Never send email to an address the user has not given.

## Known limits

Schedules were created, updated, switched off and run on a test organization through the Zoho Billing connector (tested live 2026-12); function and button create calls were checked against the connector's schemas only. Functions created through the connector return `void`, so the custom status codes (1000–1009) need the return type changed to `map` in Zoho Billing. There is no tool for connections; the user creates the connection in Zoho Billing.
