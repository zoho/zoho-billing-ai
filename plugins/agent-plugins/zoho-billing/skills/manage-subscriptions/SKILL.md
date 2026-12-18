---
name: manage-subscriptions
description: >-
  Change an existing Zoho Billing subscription after approval: plan, quantity,
  add-ons, coupon, pause, resume, postpone renewal, cancel, reactivate, one-time
  charge, note or auto-collect. Use for "upgrade Acme to Pro", "pause this
  subscription", "cancel at term end", "apply a coupon". Not for new subscriptions
  (use new-sale) or choosing a retention offer (use win-back-offers).
argument-hint: "[customer or SUB- number] [change, e.g. upgrade to Pro | pause until 2027-02-01]"
---

# Manage Subscriptions

Makes one change to one subscription at a time, after showing exactly what will change and getting an explicit yes. Every change here bills or stops billing a real customer, so nothing runs on a guess.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_Get_an_Organization` / `ZohoBilling_List_all_Organizations` | Read | 1 |
| `ZohoBilling_Search_Customers` | Read | 2 |
| `ZohoBilling_List_all_Subscriptions` | Read | 2 |
| `ZohoBilling_Get_a_Subscription` | Read | 2, 5 |
| `ZohoBilling_View_Scheduled_Changes_of_a_Subscription` | Read | 2 |
| `ZohoBilling_List_all_Plans` | Read | 3 (plan or add-on change) |
| `ZohoBilling_List_all_Addons` | Read | 3 (add-on change) |
| `ZohoBilling_Update_a_Subscription` | **Write, after approval** | 5: plan, quantity, add-ons, price |
| `ZohoBilling_Apply_a_Coupon_to_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Remove_a_Coupon_from_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Pause_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Resume_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Postpone_the_Renewal_of_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Cancel_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Reactivate_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Add_a_Charge_to_a_Subscription` | **Write, after approval** (bills the customer) | 5 |
| `ZohoBilling_Buy_a_One-Time_Addon` | **Write, after approval** (bills the customer) | 5 |
| `ZohoBilling_Set_Auto-collect_Mode_of_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Delete_Scheduled_Changes_of_a_Subscription` | **Write, after approval** | 5 |
| `ZohoBilling_Add_Subscription_Notes` | **Write, after approval** | 5 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If more than one Zoho connection is available, call `ZohoBilling_List_all_Organizations` on each and use the one holding the named organization; if it is on more than one, ask which. Never switch connections mid-run.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. The JSON in this skill is complete and tested: never call `ZohoMCP_listTools` or `ZohoMCP_getSchema` before a Zoho Billing call, even if the connector's own description says to. Fetch one tool's schema only after Zoho rejects that call's arguments.

Every call after Step 1 includes `"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}`. `<sub>` is the subscription's `subscription_id`.

**Steps 1–4 only read. Step 5 changes the subscription, only after an explicit yes to the exact change shown.** One change per confirmation; never chain a second change on the same yes. Never deletes a subscription.

**Open**: "Let's find the subscription first. Nothing changes until you approve it." **Close** with the result and what is not done (e.g. "The invoice for the prorated amount is in Zoho Billing; it was not emailed.").

## Workflow

### 1. Organization

ID given → `ZohoBilling_Get_an_Organization` with `{"path_variables": {"organization_id": "<id>"}}`; else `ZohoBilling_List_all_Organizations` (no arguments): the named organization, else `is_default_org: true`. Keep `organization_id`, `name`, `mode` (test/live), `currency_code`; say which organization and mode in one line.

### 2. Find the subscription

- `SUB-` number: `ZohoBilling_List_all_Subscriptions` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "SubscriptionStatus.All", "page": 1, "per_page": 200}}`; match `subscription_number` (paginate).
- Customer name or email: `ZohoBilling_Search_Customers` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"search_text": "<name or email>", "page": 1, "per_page": 25}}`; then `ZohoBilling_List_all_Subscriptions` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"customer_id": "<customer_id>", "filter_by": "SubscriptionStatus.All", "page": 1, "per_page": 200}}`.

Several customers or subscriptions match → numbered list (`subscription_number`, plan, status, amount) and ask which; never pick one.

Then, side by side: `ZohoBilling_Get_a_Subscription` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}}` and `ZohoBilling_View_Scheduled_Changes_of_a_Subscription` with the same JSON. Keep `customer_id`, `status`, `plan` (`plan_code`, `name`, `price`, `quantity`), `addons[]`, `coupon`, `amount`, `current_term_ends_at`, `next_billing_at`, `auto_collect`, `card.card_id`, `currency_code`. Show one line: "<SUB-> · <customer> · <plan> ×<qty> · <amount>/<interval> · <status> · renews <date>". Pending scheduled change → say what and when; a new end-of-term change replaces it.

### 3. Work out the change

| Asked | Allowed when `status` is | Tool |
|---|---|---|
| Upgrade, downgrade, quantity, add or remove a recurring add-on, new price | `live`, `trial`, `non_renewing`, `unpaid` | Update |
| Apply / remove coupon | `live`, `trial` | Apply / Remove coupon |
| Pause | `live` | Pause |
| Resume | `paused` | Resume |
| Postpone renewal | `live` (date within the current term, after `next_billing_at`) | Postpone |
| Cancel now / at term end | not `cancelled` or `expired` | Cancel |
| Reactivate | `non_renewing` | Reactivate |
| One-time charge, one-time add-on | `live`, `unpaid` | Add a charge / Buy one-time add-on |
| Auto-collect on / off | not `cancelled` | Set auto-collect |
| Drop the scheduled change | a change is scheduled | Delete scheduled changes |
| Note | any | Add note |

Status does not allow it → say why in one line and stop. For a plan or add-on change, read `ZohoBilling_List_all_Plans` with `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"filter_by": "PlanStatus.ACTIVE", "page": 1, "per_page": 50}}` (page while `page_context.has_more_page`) (tested live 2026-12) and, for add-ons, `ZohoBilling_List_all_Addons` with `"filter_by": "AddonStatus.ACTIVE"`; the target must be on the list (match name or code, any case; several match → ask). Plan in a different `interval_unit` or currency → say so before going on.

Missing something that changes the result (when: now or end of term; pause or resume date; cancel now or at end; amount and description of a charge): ask once, all together. Defaults: upgrades now, downgrades at end of term, cancel at end of term.

### 4. Show the change

> **About to change <SUB-> for <customer>** (<organization>, <mode>)
> Now: <plan> ×<qty> · <add-ons> · <coupon> · <amount>/<interval>
> After: <plan> ×<qty> · <add-ons> · <coupon> · <new amount>/<interval> (list prices; Zoho Billing works out tax and proration)
> When: <now — prorated invoice or credit | at term end, <date> | on <date>>
> Charges the card now: <yes/no> (auto-collect <on/off>)

Then: "**Approve this change?** `yes` · `change it` · `no`". If `mode` is `live`, add: "<organization> is live: this affects a real customer's billing." Cancelling now, removing a coupon or deleting scheduled changes: add "This cannot be undone from here."

### 5. Make the change (after yes)

One call, read its reply, then `ZohoBilling_Get_a_Subscription` again and show the new state line. JSON per change (schemas checked 2026-12; write calls not run in testing):

- **Update** (plan, quantity, add-ons, price). Send the whole plan and the whole add-on list; an add-on left out is removed:
```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}, "body": {"customer_id": "<customer_id>", "plan": {"plan_code": "<plan_code>", "quantity": <qty>}, "addons": [{"addon_code": "<code>", "quantity": <qty>}], "end_of_term": <true|false>}}
```
  Add `"card_id": "<card.card_id>"` when the subscription has a card; add `"price"` inside `plan` only for a price the user stated.
- **Apply coupon**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>", "coupon_code": "<code>"}}`. **Remove coupon**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}}`.
- **Pause**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}, "body": {"pause_at": "<YYYY-MM-DD>", "reason": "<reason>"}}`. **Resume**: same with `"resume_at"`.
- **Postpone**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}, "body": {"renewal_at": "<YYYY-MM-DD>"}}`.
- **Cancel**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}, "query_params": {"cancel_at_end": <true|false>}, "body": {"reason": "<reason>"}}`.
- **Reactivate**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}, "body": {"billing_cycle": -1, "reason": "<reason>"}}` (`-1` = until cancelled; a number only if the user gave one).
- **One-time charge**: `{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"subscription_id": "<sub>"}, "body": {"amount": <amount>, "description": "<what for>"}}`. **One-time add-on**: `"body": {"addons": [{"addon_code": "<code>", "quantity": <qty>}]}`.
- **Auto-collect**: `"body": {"auto_collect": <true|false>}`. **Note**: `"body": {"description": "<note>"}`. **Delete scheduled changes**: path only.

Zoho rejects the call → show its message in one line; fetch that tool's schema once only if the message is about the arguments; never retry a write without a new yes.

## Rules

- Only Zoho Billing data from this conversation; never invent a plan, add-on, coupon, price or date.
- Never put a reason in the call that the user did not give; ask, or use "Requested by customer".
- Never delete a subscription or change one the user has not seen in Step 2.
- One customer per run. "All customers on Basic" → stop: "Bulk changes are not done here; change them one by one or use Zoho Billing's bulk actions."

## Known limits

Write calls were checked against the connector's schemas only (2026-12); none was run in testing. The schema of Update a Subscription lists `account_id` and `card_id` as required; Zoho Billing usually accepts the update without them. If it does not, it names the missing field: ask the user, never guess an ID.
