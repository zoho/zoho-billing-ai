# Check automations that already run

Used by automate-tasks for "did my workflow run", "why did my function fail", "run the scheduler now" or "turn off <name>". The organization is already chosen (automate-tasks Step 1); `<org>` is its `organization_id`. Steps 1–3 only read; step 4 re-runs or switches automations, only after an explicit yes. Never edits a script here: a broken script goes back to automate-tasks Step 7.

Period: `<from>` = today − 7 days, `<to>` = today, unless asked ("this month", dates).

## 1. What ran (in parallel)

1. Workflow runs, skipped first — `ZohoBilling_Get_Workflow_Logs_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<from>", "to_date": "<to>", "status": "skipped", "sort_column": "date", "sort_order": "D", "page": 1, "per_page": 200, "response_option": 1}}
```
   And the same without `status`, `"response_option": 3`, for the total runs.
2. Due next — `ZohoBilling_Get_Upcoming_Workflows_Report`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.NextWeek", "page": 1, "per_page": 200, "response_option": 1}}
```
3. Custom function runs — `ZohoBilling_List_all_Custom_Function_Execution_History`:
```json
{"query_params": {"organization_id": "<org>", "from_date": "<from>", "to_date": "<to>", "sort_column": "history_time", "page": 1, "per_page": 200}}
```
4. Scheduler runs — `ZohoBilling_List_all_Custom_Scheduler_Execution_History`:
```json
{"query_params": {"organization_id": "<org>", "from_date": "<from>", "to_date": "<to>", "page": 1, "per_page": 200}}
```
5. Email alerts that failed — `ZohoBilling_List_all_Email_Alert_Execution_History`:
```json
{"query_params": {"organization_id": "<org>", "filter_by": "Status.Failure", "from_date": "<from>", "to_date": "<to>", "page": 1, "per_page": 200}}
```

Zoho ignores `from_date`/`to_date` on both history calls and rejects `filter_by` on the function history (error 101007; tested live 2026-12): keep only rows whose `history_time` falls in the period.

A call refused with "not enabled" or no access → one line ("Custom functions are not available on this plan") and go on. User named one workflow, function, scheduler or alert → keep only its rows (match name, any case).

## 2. Which are switched off

Only if a row in step 1 failed or something the user named has no runs: `ZohoBilling_List_all_Custom_Functions` with `{"query_params": {"organization_id": "<org>", "filter_by": "Entity.All", "page": 1, "per_page": 200}}`, `ZohoBilling_List_all_Custom_Schedulers` with `{"query_params": {"organization_id": "<org>", "page": 1, "per_page": 200}}`, `ZohoBilling_List_all_Email_Alerts` with `{"query_params": {"organization_id": "<org>", "action": "alert", "filter_by": "Entity.All", "page": 1, "per_page": 200}}`. The functions list returns every workflow rule: keep those with `action_type` `customfunction`. Keep name, ID, entity, active or inactive.

## 3. Show it

> **<organization>: automations, <from> to <to>**
> Workflow runs: <n> · skipped <n> | Custom functions: <n> runs · failed <n> | Schedulers: <n> runs · failed <n> | Email alerts failed: <n>
> Due in the next week: <n> workflow actions

Then the failures, newest first, at most 20, as a table `# | Automation | Record | When | Cause`. Cause from the row's message (error text, skip reason); none → "No reason given in Zoho Billing". Group repeats: same function and same error 3+ times → one row "<n> failures: <error>". Then:

- Skipped workflow runs: the record and the reason; a condition that did not match is not a fault, so say so.
- A named automation with no runs and switched off: "<name> is inactive, so it did not run."
- A named automation with no runs, still active: "No runs in this period; check its trigger in Settings → Automation."
- Due next: up to 5 lines `<when> · <workflow> · <record>`.

Next moves, numbered, only those that apply: re-run failed functions (only failures whose cause is fixed or temporary: timeouts, an outside service down; a code error will fail again, so say "fix the function first"); run a scheduler now; switch an automation on or off.

> **What should I do?** `re-run 1, 3` · `re-run all failed` · `run <scheduler> now` · `turn on <name>` · `none`

## 4. Act (after yes)

Before acting, list each action with what it will touch ("re-runs <function> on INV-00042, using the invoice as it is now"). If `mode` is `live`: "<organization> is live: re-runs act on real records and may send emails or update other apps." Then a final yes.

- One failed run: `ZohoBilling_Re-execute_a_Failed_Custom_Function` with `{"path_variables": {"history_id": "<history_id>"}, "query_params": {"organization_id": "<org>", "use_latest_entity_data": true}}` (`true` = the record as it is now; say so).
- Several: `ZohoBilling_Re-execute_Multiple_Failed_Custom_Functions` with `{"query_params": {"organization_id": "<org>", "history_ids": "<id1>,<id2>"}}` (at most 200).
- Scheduler now: `ZohoBilling_Run_a_Custom_Scheduler_Now` with `{"path_variables": {"customscheduler_id": "<id>"}, "query_params": {"organization_id": "<org>"}}`.
- On or off: function and alert tools take `{"path_variables": {"workflow_id": "<id>"}, "query_params": {"organization_id": "<org>"}}`; scheduler tools take `"customscheduler_id"` in place of `"workflow_id"`.

One call at a time; read each reply. On failure stop, report done and not done, no retry. Then re-read the history for the same period and show the new result per row.

## Rules

- Only Zoho Billing data from this conversation; never guess a cause the row does not give.
- Never re-run a function, run a schedule or switch an automation the user has not seen in step 3.
- Tables of at most 5 short columns; long errors cut to one line.

Tested: calls checked against the connector's schemas only (2026-12); the test organization's server did not carry these tools, so none was run. Row field names are read as returned; if a field named here is missing, use the closest one in the reply and say so.
