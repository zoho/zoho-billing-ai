# Recipes

Starting points for common needs in automate-tasks. Adapt names, fields and values to the organization (Steps 2–3), follow [deluge-rules.md](deluge-rules.md), and show the result in Step 5 like any other design. `<conn>` is the user's Zoho Billing connection link name. Scripts follow the documented syntax but were not run in testing (2026-12): always test on one record first (Step 7).

## 1. Tell sales which trials end this week

**When**: schedule, every Monday 09:00. **Pieces**: one schedule. **Scope**: `ZohoSubscriptions.subscriptions.READ`. Based on Zoho's own example ([Schedules](https://www.zoho.com/in/billing/help/settings/automation/schedules.html)).

```deluge
// Schedule: every Monday. Emails the sales team the trials that end in the next 7 days.
// Connection: <conn> (ZohoSubscriptions.subscriptions.READ)
salesEmail = "<sales team address>";
orgID = organization.get("organization_id");
apiRoot = organization.get("api_root_endpoint");
weekEnd = zoho.currentdate.addDay(7);
rows = "";
response = invokeUrl
[
	url: apiRoot + "/subscriptions?organization_id=" + orgID + "&filter_by=SubscriptionStatus.TRIAL&per_page=200"
	type: GET
	connection: "<conn>"
];
responseCode = response.get("code");
if(responseCode == 0)
{
	for each sub in response.get("subscriptions").toList()
	{
		if(sub.get("trial_ends_at").toDate() <= weekEnd)
		{
			rows = rows + "<tr><td>" + sub.get("customer_name") + "</td><td>" + sub.get("plan_name") + "</td><td>" + sub.get("trial_ends_at") + "</td></tr>";
		}
	}
	if(rows != "")
	{
		sendmail
		[
			from: zoho.adminuserid
			to: salesEmail
			subject: "Trials ending this week"
			message: "<table><tr><th>Customer</th><th>Plan</th><th>Trial ends</th></tr>" + rows + "</table>"
		]
	}
}
else
{
	info "Could not read trials: " + response.get("message");
}
```

## 2. Late fee on invoices unpaid 7 days after the due date

**When**: function on `invoice`, date trigger `due_date`, 7 days `after`, 09:00, filter `status` is `overdue`. **Pieces**: one function. **Scopes**: `ZohoSubscriptions.subscriptions.CREATE`. Built-in first: if the user only wants a reminder, use chase-overdue-invoices instead. Tell the user before building: the fee is a charge on the subscription, so it appears on the **next** subscription invoice, not on the overdue one; invoices with no subscription (one-time invoices) are skipped and never charged a fee.

```deluge
// Function: invoice, 7 days after due date, only overdue invoices.
// Adds a one-time late-fee charge to the invoice's subscription; it is billed on the next invoice.
// Connection: <conn> (ZohoSubscriptions.subscriptions.CREATE)
feePercent = 2;
orgID = organization.get("organization_id");
apiRoot = organization.get("api_root_endpoint");
balance = invoice.get("balance").toDecimal();
subs = invoice.get("subscriptions");
// first test run: check that the invoice map has "subscriptions" (info invoice;)
if(balance > 0 && subs != null && subs.size() > 0)
{
	subscriptionID = subs.get(0).get("subscription_id");
	fee = (balance * feePercent / 100).round(2);
	payload = Map();
	payload.put("amount", fee);
	payload.put("description", "Late fee for " + invoice.get("invoice_number"));
	headers = Map();
	headers.put("Content-Type", "application/json");
	response = invokeUrl
	[
		url: apiRoot + "/subscriptions/" + subscriptionID + "/charge?organization_id=" + orgID
		type: POST
		headers: headers
		body: payload.toString()
		connection: "<conn>"
	];
	responseCode = response.get("code");
	if(responseCode == 0)
	{
		info "Late fee " + fee + " added for " + invoice.get("invoice_number");
	}
	else
	{
		info "Late fee failed: " + response.get("message");
	}
}
else
{
	info "Skipped " + invoice.get("invoice_number") + ": paid or not linked to a subscription";
}
```
Invoice-only businesses (no subscriptions): say this recipe needs a subscription and suggest a reminder instead.

## 3. Mark a subscription as VIP with one click

**When**: a person clicks **Mark as VIP** on a subscription. **Pieces**: custom field `VIP` (`check_box`, entity `invoice`, which holds subscription fields), and a button on `subscriptions`, `details_page`, shown only when VIP is not ticked. **Scope**: `ZohoSubscriptions.subscriptions.UPDATE`.

```deluge
// Button: subscriptions, details page. Ticks the VIP custom field and adds a note.
// Connection: <conn> (ZohoSubscriptions.subscriptions.UPDATE)
orgID = organization.get("organization_id");
apiRoot = organization.get("api_root_endpoint");
subscriptionID = subscriptions.get("subscription_id");
headers = Map();
headers.put("Content-Type", "application/json");
field = Map();
field.put("label", "VIP");
field.put("value", "true");
payload = Map();
payload.put("custom_fields", {field});
response = invokeUrl
[
	url: apiRoot + "/subscriptions/" + subscriptionID + "/customfields?organization_id=" + orgID
	type: POST
	headers: headers
	body: payload.toString()
	connection: "<conn>"
];
resultMap = Map();
if(response.get("code") == 0)
{
	resultMap.put("code", 0);
	resultMap.put("message", subscriptions.get("subscription_number") + " is now VIP");
}
else
{
	resultMap.put("code", 1);
	resultMap.put("message", "Could not mark as VIP: " + response.get("message"));
}
return resultMap;
```

## 4. Tag each new customer with a sales region

**When**: function on `customer`, event `customer_added`. **Pieces**: custom field `Region` (`dropdown`, entity `customer`, options from the user, e.g. Americas, EMEA, APAC), one function. **Scope**: `ZohoSubscriptions.customers.UPDATE`.

```deluge
// Function: customer added. Sets the Region field from the billing country.
// Connection: <conn> (ZohoSubscriptions.customers.UPDATE)
regionByCountry = {"U.S.A.":"Americas", "Canada":"Americas", "United Kingdom":"EMEA", "Germany":"EMEA", "India":"APAC", "Australia":"APAC"};
defaultRegion = "Unassigned";
orgID = organization.get("organization_id");
apiRoot = organization.get("api_root_endpoint");
address = customer.get("billing_address");
region = defaultRegion;
if(address != null && regionByCountry.containsKey(address.get("country")))
{
	region = regionByCountry.get(address.get("country"));
}
field = Map();
field.put("label", "Region");
field.put("value", region);
payload = Map();
payload.put("custom_fields", {field});
headers = Map();
headers.put("Content-Type", "application/json");
response = invokeUrl
[
	url: apiRoot + "/customers/" + customer.get("customer_id") + "?organization_id=" + orgID
	type: PUT
	headers: headers
	body: payload.toString()
	connection: "<conn>"
];
responseCode = response.get("code");
if(responseCode == 0)
{
	info customer.get("display_name") + " → " + region;
}
else
{
	info "Region not set: " + response.get("message");
}
```
`Unassigned` must be one of the dropdown options, or leave the field empty instead.

## 5. Email the account manager when a subscription is cancelled

**When**: function on `subscriptions`, event `subscription_cancelled`. **Pieces**: one function. **Scope**: none (reads only the record it receives). Built-in first: if a fixed email template is enough, an email alert on the same event needs no script.

```deluge
// Function: subscription cancelled. Emails the account manager the details.
// No API call, so no connection is needed.
managerEmail = "<account manager address>";
cust = subscriptions.get("customer");
sendmail
[
	from: zoho.adminuserid
	to: managerEmail
	subject: "Cancelled: " + cust.get("display_name") + " (" + subscriptions.get("subscription_number") + ")"
	message: "Customer: " + cust.get("display_name") + "<br>Plan: " + subscriptions.get("plan").get("plan_code") + "<br>Amount: " + subscriptions.get("currency_code") + " " + subscriptions.get("amount") + "<br>Cancelled on: " + zoho.currentdate
]
info "Notified " + managerEmail;
```

## Ideas that need care

- **Approval before upgrades**: a custom field (dropdown Approved / Pending) plus an edit-trigger function that adds a note and emails the approver when a quote is over an amount. Deluge cannot block a user's action; say so.
- **Contract end dates**: a `date` custom field on subscriptions and a date-trigger function 30 days before it to email the account manager.
- **Sync to another app**: only through that app's Zoho connection (for example Zoho CRM); never a pasted URL with a secret in it.
