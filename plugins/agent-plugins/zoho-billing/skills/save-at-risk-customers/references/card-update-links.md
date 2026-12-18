# Card-update links

Read only when the user approves card-update links in Step 5 of save-at-risk-customers. Each call is a write (it creates a hosted page; no money moves).

One call per subscription with `ZohoBilling_Create_a_Hosted_Page_to_Update_Card`:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<organization_id>"}, "body": {"subscription_id": "<subscription ID>"}}
```

Use the row's `subscription_id`; if the row has only `subscription_number` and the call rejects it, stop and say so — never guess an ID. List each link as `1. Customer → <link> · expires <time if given>` and say "Send each link to the customer; this skill does not email." On a failure, stop and report; do not retry.
