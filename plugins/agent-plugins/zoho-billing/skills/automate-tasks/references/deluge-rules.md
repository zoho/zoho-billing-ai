# Deluge rules for Zoho Billing scripts

Read before writing any script in automate-tasks. Every rule below comes from the page linked next to it (checked 2026-12). If a need is not covered here, open the [Deluge help](https://www.zoho.com/deluge/help/) page for it before using the syntax, and tell the user to check that line in the Deluge editor.

## What the script receives

[Billing functions](https://www.zoho.com/in/billing/help/settings/automation/functions.html):

- A **function** (event, create/edit or date trigger, or button) receives three maps: the record, `organization` and `user`. The record's map is named by module: `subscriptions`, `invoice`, `estimate` (quote), `customer`, `plan`, `addon`, `coupon`, `item`, `expense`.
- A **schedule** receives only `organization` ([Schedules](https://www.zoho.com/in/billing/help/settings/automation/schedules.html)); it fetches its records itself.
- Read values with `.get("<field>")`, for example `subscriptions.get("subscription_id")`, `invoice.get("balance")`, `organization.get("organization_id")`. Dates and amounts also have `<field>_formatted`.
- To see every field of a map, put `info subscriptions;` in the script and run it once; the map appears under Log Messages.
- Useful `organization` keys: `organization_id`, `currency_code`, `time_zone`, `api_root_endpoint` (the API root for the organization's data centre).
- **Amounts**: a record's `amount` is in its own `currency_code`, with no exchange rate in list replies (tested live 2026-12: USD and INR subscriptions in one organization). Compare a threshold only on records in the organization's `currency_code` (or the currency the user names), count and report the others as left out, and never add amounts in different currencies.

## Calling Zoho Billing from a script

Always build the URL from `organization`, never a fixed domain or a written organization ID ([Schedules](https://www.zoho.com/in/billing/help/settings/automation/schedules.html), [API data centres](https://www.zoho.com/billing/api/v1/introduction/)):

```deluge
orgID = organization.get("organization_id");
apiRoot = organization.get("api_root_endpoint");
```

Read ([invokeUrl task](https://www.zoho.com/deluge/help/webhook/invokeurl-api-task.html)):

```deluge
response = invokeUrl
[
	url: apiRoot + "/subscriptions?organization_id=" + orgID + "&filter_by=SubscriptionStatus.TRIAL"
	type: GET
	connection: "<connection_link_name>"
];
subscriptionList = response.get("subscriptions").toList();
```

Write (JSON body as text with a matching content type, as the invokeUrl page describes):

```deluge
payload = Map();
payload.put("amount", 25);
payload.put("description", "Late fee");
headers = Map();
headers.put("Content-Type", "application/json");
response = invokeUrl
[
	url: apiRoot + "/subscriptions/" + subscriptionID + "/charge?organization_id=" + orgID
	type: POST
	headers: headers
	body: payload.toString()
	connection: "<connection_link_name>"
];
```

- **Success check**: Zoho Billing replies with `"code": 0` on success (sample responses on the [zoho.billing task pages](https://www.zoho.com/deluge/help/billing/update-record.html)). After every call, store the code first, then test it: `responseCode = response.get("code");` then `if(responseCode == 0) { ... } else { info "Failed: " + response.get("message"); }` (see Save checks).
- **Timeout**: a call that takes more than 40 seconds fails with a socket timeout.
- **Cost**: every executed call counts against the organization's external-call limit, so a call inside a loop of 50 records is 50 calls.
- **Connection**: the `connection` value is the link name of a Zoho Billing connection the user creates in Settings → Developer Data → Connections ([Billing functions](https://www.zoho.com/in/billing/help/settings/automation/functions.html), [connections](https://www.zoho.com/deluge/help/connections.html)). Never put a token, password or API key in a script.
- **Scopes** on the connection: `ZohoSubscriptions.<module>.READ` to read, and `.CREATE`, `.UPDATE` or `.DELETE` for writes, for each module the script touches (for example `ZohoSubscriptions.subscriptions.READ`, named on the [Schedules](https://www.zoho.com/in/billing/help/settings/automation/schedules.html) page). Confirm the exact scope on the API page of each endpoint.
- **zoho.billing tasks** exist for simple work: `zoho.billing.create(module, orgID, dataMap, connection)`, `zoho.billing.update(module, orgID, recordID, dataMap, connection)`, `zoho.billing.retrieve(module, orgID, recordID, connection)`, `zoho.billing.getList(module, orgID, perPage, page, connection)` ([create](https://www.zoho.com/deluge/help/billing/create-record.html), [update](https://www.zoho.com/deluge/help/billing/update-record.html), [retrieve](https://www.zoho.com/deluge/help/billing/fetch-record-by-id.html), [getList](https://www.zoho.com/deluge/help/billing/fetch-records.html)). They cannot filter a list or run actions such as cancel, pause or charge; use invokeUrl for those. In a schedule, use invokeUrl to read lists too: a script calling `zoho.billing.getList` was refused at save with "Improper Statement" (tested live 2026-12).

## Save checks (Zoho checks the script when the function or schedule is created)

Zoho refuses a script it cannot parse and names a line. These are the refusals seen and what fixed them (tested live 2026-12, schedule create):

| Zoho's message | Cause | Fix |
|---|---|---|
| `Expecting ';', Found 'if'` on the line after an invokeUrl block | an `if` straight after `];` | store a value first: `responseCode = response.get("code");`, then `if(responseCode != 0)`. Zoho's own examples always put an assignment after `];`. |
| `Improper Statement ... missing ';' ... or incomplete expression` | `zoho.billing.getList(...)` in a schedule | read with invokeUrl as above |
| `Connection '<name>' does not exist` | no connection with that link name in **this** organization (connections belong to one organization) | ask the user for the exact link name from Settings → Developer Data → Connections in that organization, or to create it; never guess |

Before every create or update, check the script against this list:

1. After every `];`, the next line is an assignment.
2. Test values stored in variables (`responseCode`, `hasMore`, `subscriptionList`); no `if(response.get(...).get(...))` chains.
3. Comments only at the top and between top-level blocks, not inside loops or `if` blocks (every script Zoho accepted in testing was written this way).
4. Every statement ends with `;`; every `[` block ends with `];`; braces balance.
5. The connection link name is one the user confirmed for this organization.

**After a refusal:** the line number Zoho gives can be one or two lines off, so read that line and the statement before it. Fix the cause, show the user the changed lines, and send the corrected script. **Never send the same script again**: an unchanged script fails the same way, and changing a connection's scopes does not fix a parse error.

## Endpoints used most

From the [Subscriptions API](https://www.zoho.com/billing/api/v1/subscription/) and [Customers API](https://www.zoho.com/billing/api/v1/customers/); all take `?organization_id=<orgID>`:

| Action | Method and path |
|---|---|
| List subscriptions (filter) | `GET /subscriptions?filter_by=SubscriptionStatus.<STATUS>&page=<n>&per_page=200` |
| One subscription | `GET /subscriptions/{subscription_id}` |
| Add a one-time charge | `POST /subscriptions/{subscription_id}/charge` with `amount`, `description` |
| Add a note | `POST /subscriptions/{subscription_id}/notes` with `description` |
| Set custom fields | `POST /subscriptions/{subscription_id}/customfields` with `custom_fields: [{label, value}]` |
| Cancel | `POST /subscriptions/{subscription_id}/cancel` (add `&cancel_at_end=true` for term end) |
| Pause / resume | `POST /subscriptions/{subscription_id}/pause` / `/resume` |
| Postpone renewal | `POST /subscriptions/{subscription_id}/postpone` |
| Update a customer | `PUT /customers/{customer_id}` |

Not on this list → find it on the [Zoho Billing API](https://www.zoho.com/billing/api/v1/introduction/) page before using it.

## Language

- **Maps and lists**: `m = Map(); m.put("k", v); m.get("k");`, `m.keys()`, `l.size()`, `containsKey`, `isEmpty` ([collection functions](https://www.zoho.com/deluge/help/functions/collection.html)). A list from a reply: `response.get("subscriptions").toList()`.
- **Loops**: only `for each item in list { }` and `for each index i in list { }` ([for each element](https://www.zoho.com/deluge/help/list-manipulations/for-each-element.html), [for each index](https://www.zoho.com/deluge/help/list-manipulations/for-each-index.html)); `break` and `continue` exist ([break](https://www.zoho.com/deluge/help/misc-statements/break.html)). **There is no while loop**, so page through a list with a fixed list of page numbers:

```deluge
pages = {1, 2, 3, 4, 5};
for each pageNo in pages
{
	response = invokeUrl
	[
		url: apiRoot + "/subscriptions?organization_id=" + orgID + "&filter_by=SubscriptionStatus.LIVE&page=" + pageNo + "&per_page=200"
		type: GET
		connection: "<connection_link_name>"
	];
	responseCode = response.get("code");
	if(responseCode != 0)
	{
		info "Could not read page " + pageNo + ": " + response.get("message");
		break;
	}
	subscriptionList = response.get("subscriptions").toList();
	for each sub in subscriptionList
	{
		info sub.get("subscription_number");
	}
	hasMore = response.get("page_context").get("has_more_page");
	if(hasMore != true)
	{
		break;
	}
}
```
  Five pages × 200 = at most 1,000 records a run; say so in the limits.
- **Dates**: `zoho.currentdate` ([Zoho variables](https://www.zoho.com/deluge/help/system-variables.html)); `"2026-12-17".toDate()` ([toDate](https://www.zoho.com/deluge/help/functions/common/todate.html)); `d.addDay(7)` ([addDay](https://www.zoho.com/deluge/help/functions/datetime/addday.html)); `daysBetween(start, end)` ([daysBetween](https://www.zoho.com/deluge/help/functions/datetime/daysbetween.html)); `d.toString("yyyy-MM-dd")`.
- **Numbers**: `invoice.get("balance").toDecimal()` ([toDecimal](https://www.zoho.com/deluge/help/functions/common/todecimal.html)); `amount.round(2)` ([round](https://www.zoho.com/deluge/help/functions/number/round.html)).
- **Errors**: wrap the calls in `try { } catch (e) { info e.message + " at line " + e.line; }` ([try-catch](https://www.zoho.com/deluge/help/misc-statements/try-catch.html)).
- **Logs**: `info <value>;` writes to the execution log ([info](https://www.zoho.com/deluge/help/debug/info.html)).
- **Email**: `sendmail [ from: zoho.adminuserid to: "<address>" subject: "<text>" message: "<html>" ]` (used in the [Schedules](https://www.zoho.com/in/billing/help/settings/automation/schedules.html) examples). Only addresses the user gave. `zoho.adminuserid` and `zoho.loginuserid` are one address each (the organization's admin user), not every admin. A run logs the email as sent even when the mailbox never gets it (mail from a test environment may not be delivered), so when the user reports no email, say the script sent it and suggest checking Spam and Sent.

## Return values

- Event, create/edit and date functions created through the connector return `void`: end the script without a `return`.
- Button scripts must return a map with `code` (0 = success) and an optional `message` shown to the user (connector schema for Create a Custom Button):
```deluge
resultMap = Map();
resultMap.put("code", 0);
resultMap.put("message", "Marked as VIP");
return resultMap;
```

## Every script has

1. A header comment: trigger, what it does, connection link name and scopes.
2. Inputs read from the record or `organization` map, never written in.
3. One block per action, each with a comment and the `code == 0` check.
4. An `info` line per record changed, so the test run shows what happened.
5. Values the user may change later (fee percent, days, email address) as named variables at the top.
