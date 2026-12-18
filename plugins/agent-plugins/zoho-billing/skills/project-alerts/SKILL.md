---
name: project-alerts
description: >-
  Read-only check of Zoho Billing projects and timesheets: over or near budget,
  unbilled hours and expenses, overdue project invoices, stalled projects, fixed fees
  slipping, one action per alert, plus weekly hours per person. Use for "how are my
  projects doing", "any project over budget", "what can I bill", "timesheet summary".
  Not for overdue invoices across customers (use chase-overdue-invoices).
argument-hint: "[organization] [project name | timesheet]"
---

# Project Alerts

Zoho Billing tracks project budgets, time and expenses but does not say when a project needs attention. This checks every active project at once and reports only what needs a decision today. Works for invoice-only and subscription businesses.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_List_all_Projects` | Read | 2a |
| `ZohoBilling_Get_Project_Summary_Report` | Read | 2b |
| `ZohoBilling_Get_Timesheet_Details_Report` | Read | 2c, 5 |
| `ZohoBilling_List_all_Expenses` | Read | 2d, 3d |
| `ZohoBilling_Get_a_Project` | Read | 3a |
| `ZohoBilling_List_all_Time_Entries` | Read | 3b, 3c, 5 |
| `ZohoBilling_List_all_Invoices_of_a_Project` | Read | 3e |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

- `List_*` calls take `"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}`; `Get_*_Report` calls take `"organization_id"` inside `query_params` instead.
- `"response_option": 3` returns only `page_context.total` and `page_context.sum_columns` (no rows): use it for every total.
- Expenses: `status` and `project_id` combine; never add `filter_by` to the same call. Check `page_context.search_criteria` lists each condition, else do not use the number.
- Up to four reads at a time. Hours come as `HH:MM` text; do the arithmetic in minutes. Amounts may come as text: read them as numbers.

**Read only.** Never logs or changes time entries, changes a project or creates an invoice.

Arguments: `organization` (id or name; default org if omitted) · `project name` (check only this one) · `timesheet` (any hours-only question: Steps 1, 2a and 5 only).

General questions ("how do I set a project budget?"): answer from [project-metrics.md](references/project-metrics.md) without calling Zoho Billing, then offer to check their projects. Read that file only for such questions.

**Open**: "Here's what needs attention in your projects. This only reads." (timesheet-only: "Here's the time logged. This only reads."). **Close** with the Step 6 actions; no alerts → only the schedule tip.

## 1. Organization

`ZohoBilling_List_all_Organizations` (no arguments), or `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}` if an id was given; the named org, else `is_default_org: true`. State name and `mode` (test/live) in one line; `<org>` = `organization_id`; keep `currency_code`. Lookup fails → one-line error, stop.

## 2. All projects at once (in parallel)

**2a.** `List_all_Projects` — the active set (`project_id`, `project_name`, `customer_name`, `billing_type`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "Status.Active", "sort_column": "created_time", "page": 1, "per_page": 25}}
```
**2b.** `Get_Project_Summary_Report` — budget and billing for every project (all statuses; keep the active ids). `projects[]`: `log_time`, `budget_hours` (`HH:MM`, or 0), `budget_amount`, `logged_amount`, `billed_hours`, `billed_amount`, `unbilled_hours`, `unbilled_amount`, `fcy_rate`, `billing_type`, `is_loggedhours_exceeded`. Fixed-fee projects return `""` for billed/unbilled fields.
```json
{"query_params": {"organization_id": "<org>", "page": 1, "per_page": 200}}
```
**2c.** `Get_Timesheet_Details_Report` — last 28 days per project (`time_entries[]`: `project_id`, `log_time`, `time_entry_details[].log_date`):
```json
{"query_params": {"organization_id": "<org>", "filter_by": "Date.CustomDate", "from_date": "<today-28>", "to_date": "<today>", "group_by": "projects", "page": 1, "per_page": 200}}
```
**2d.** `List_all_Expenses` — unbilled expenses, all projects (`page_context.total`, `sum_columns.bcy_total`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "Status.Unbilled", "response_option": 3}}
```

No active projects: for a timesheet question go to Step 5; otherwise say "<organization> has no active projects. Projects and timesheets are under **Time Tracking** in Zoho Billing: log hours against a customer's project and bill them on an invoice, next to the customer's subscription." and stop.

Named project not in 2a: find it in 2b; inactive → say so, check anyway; absent → "There is no project called <name>.", list active names, stop.

## 3. Per-project follow-ups (only where needed)

| Call | When | JSON | Read |
|---|---|---|---|
| 3a `Get_a_Project` | Project at ≥ 80% of `budget_hours`/`budget_amount`, both budgets 0, fixed fee (2b billed fields `""`), or named by the user | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"project_id": "<id>"}}` | `budget_type` (empty = no budget; `hours_per_task`/`hours_per_staff` = check `tasks[]`/`users[]` `budget_hours` vs `total_hours`), `budget_threshold` (default 80), `is_budget_threshold_notification_enabled`, `rate`, `un_billed_amount` (fixed fee not invoiced yet) |
| 3b `List_all_Time_Entries` | `unbilled_hours` > 0 | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"project_id": "<id>", "filter_by": "Status.Unbilled", "sort_column": "log_date", "sort_order": "A", "page": 1, "per_page": 1}}` | oldest unbilled `log_date` |
| 3c `List_all_Time_Entries` | Project absent from 2c (no time in 28 days) | same without `filter_by`, `"sort_order": "D"` | last `log_date` (none = never logged) |
| 3d `List_all_Expenses` | 2d total > 0 | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"status": "unbilled", "project_id": "<id>", "response_option": 3}}` | `sum_columns.bcy_total` |
| 3e `List_all_Invoices_of_a_Project` | Every checked project | `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"project_id": "<id>"}, "query_params": {"sort_column": "date", "page": 1, "per_page": 25}}` | overdue = `balance` of rows with `status` `overdue` |

Detail at most 5 projects per run (named, else most `unbilled_amount` or nearest budget); say how many were left, offer `next 5`. Budget 0 = "no budget there", never "over budget". Missing field → skip its alerts, say so once.

## 4. Alerts

| Alert | When | Numbers |
|---|---|---|
| **Over budget** | `log_time` > `budget_hours`, `logged_amount` > `budget_amount` (cost budget; **skip for `fixed_cost_for_project`**, whose `budget_amount` is the fee, not a cost budget), or a task/person over its own budget | Used vs budget, by how much; name the task/person |
| **Near budget** | Used ≥ `budget_threshold`% but not over | % used, hours left; with 2c pace (28-day hours ÷ 4 per week) "runs out around <date>" |
| **Not billed** | `unbilled_hours` or `unbilled_amount` > 0, unbilled expenses, or a fixed fee not invoiced | Hours, `unbilled_amount`, expenses, "waiting since <3b date>" |
| **Unpaid** | Overdue project invoices (3e) | Overdue amount, oldest due date |
| **Stalled** | Last entry (2c or 3c) ≥ 14 days ago | Date of last entry |
| **Fixed fee slipping** | `billing_type` `fixed_cost_for_project` and `log_time` > `budget_hours` | Effective rate = `fcy_rate` ÷ hours logged |
| **No budget** | `budget_hours` and `budget_amount` both 0 or empty (decide from the amounts, not `budget_type`, which can be empty even with a budget; tested live 2026-12) | "No budget set" |

Amounts as Zoho returns them; never multiply hours by a rate (except fixed-fee effective rate). Most money at stake first; max 5 short columns:

> **<organization>: <n> active projects · <a> alerts** (amounts in <currency>)
> Not billed yet: <hours> worth <amount> · <expenses> in unbilled expenses

| # | Project | Alert | Numbers | Do this |
|---|---|---|---|---|
| 1 | Clubhouse · Lakeview | Over budget | 38h of 30h | Talk to customer |

Then "On track: <names>." Fixed-fee project with hours logged → one line with its effective hourly rate.

## 5. Timesheets

Totals: `List_all_Time_Entries` twice, `Date.ThisWeek` and `Date.PreviousWeek` (`page_context.total`, `sum_columns.log_time_formatted`):
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "Date.ThisWeek", "response_option": 3}}
```
> **Timesheets:** <hours> this week so far · <hours> last week

No time last week while projects are active → alert "No time was logged last week."

Per person (user asked who, or `timesheet`, and last week > 0): `Get_Timesheet_Details_Report`, one line per `time_entries[]` row: `user_name` · `log_time` · `billable_hours` (non-billable fixed-fee hours = "fixed-fee hours"). If 3a ran, name people in those projects' `users[]` with no time. Day by day: list each person's `time_entry_details[]` by `log_date`.
```json
{"query_params": {"organization_id": "<org>", "filter_by": "Date.PreviousWeek", "group_by": "users", "page": 1, "per_page": 100}}
```

## 6. What to do

| Alert | Action |
|---|---|
| Not billed | In Zoho Billing: open the project → **New Transaction** → **Create Invoice** → set **Bill up to** → choose how hours are grouped → include unbilled expenses → **Save and Send** |
| Over budget | Talk to the customer before more hours go in: agree extra budget or reduce scope, then raise the project budget |
| Near budget | Tell the customer now how many hours are left and when they run out |
| Unpaid | **"Send payment reminders to <customer>"** (chase-overdue-invoices); suggest at most once |
| Stalled | Finished: bill the rest and mark inactive. Not finished: find the blocker |
| Fixed fee slipping | Price the next fixed-fee job from the real hours; bill extra requests separately |
| No budget | Set an hours or cost budget so overruns show before the invoice does |
| No time last week | Ask the team to log time daily; unlogged hours cannot be billed |

Tips, only when they apply: budget set, `is_budget_threshold_notification_enabled` false → "Switch on the project's budget alert to get warned at <threshold>%." · Hourly project with time in each of the last 4 weeks → "A retainer plan (monthly subscription) could bill this automatically." · Once at the end: "This check only reads, so it can run on a schedule. Ask me to run it every Monday morning."

## Rules

- Only live Zoho Billing data from this conversation; failed call → say so, drop that part. Never use files, logs or memory for numbers.
- Projects without alerts get one mention in "On track". Do not repeat calls; reuse results.
- Profit cannot be shown (no staff cost rates in Zoho Billing).
