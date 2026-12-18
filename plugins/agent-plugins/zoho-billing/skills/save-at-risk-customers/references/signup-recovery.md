# Win back checkout drop-outs

Used by save-at-risk-customers when the user wants a recovery action per lost signup or abandoned cart ("run recovery", "abandoned cart recovery", "who didn't finish signing up"). Propose-only: never sends emails, creates coupons or changes records.

- **Lost opportunities**: checkout payment failed, so the signup never completed.
- **Abandoned carts**: chose a plan on a hosted checkout page and left before paying. Highest intent.

Window: the last 7 days (or the days the user names, at most 30). The organization is already chosen. Read `config/recovery-matrix.yaml` ([../../../config/recovery-matrix.yaml](../../../config/recovery-matrix.yaml)) once: `currency`, `value_tiers`, `value_tiers_by_currency`, `recency_tiers`, `lost_opportunity_matrix`, `abandoned_cart_matrix`. Never hardcode its values; if it is missing or does not parse, stop and say so. If `value_tiers_by_currency` has an entry for the organization's `currency_code`, use it as the value tiers and say so in one line. Otherwise amounts are in the file's `currency`: if that differs from the organization's `currency_code`, say once "The value tiers are set in <currency> but <org> bills in <currency_code>; tell me the amounts to use, or I'll apply them as numbers in <currency_code>." Amounts the user gives in the request or in their standing instructions (CLAUDE.md, a Claude Project's instructions), for example "high value above ₹4,00,000", replace the file's; say which you used.

### 1. Both reports (side by side)

```json
{"query_params": {"organization_id": "<org>", "from_date": "<today − days>", "to_date": "<today>", "page": 1, "per_page": 200}}
```

- **Lost opportunities**: needs `page` and `per_page` in the call, but ignores them and `response_option` and returns the whole window in `payments` (up to 2,000 rows). Call it once.
- **Abandoned carts**: rows in `abandoned_carts` (or the list in the reply); next page only while `page_context.has_more_page` is `true`. If it fails with "Abandoned cart tracking is disabled" (code `107425`), record 0 carts, note it for step 4 and continue.

Both empty → "No lost signups or abandoned carts in the last <days> days." If abandoned cart tracking is off, add the tip from step 4. Stop.

### 2. Normalize

Per row keep: source, customer name, email, plan, `lost_value`, currency, event date, `days_since` (today − event date), and the error reason (lost opportunities). Row field names are not confirmed on real rows; take the first present, else leave blank:

| Field | Lost opportunity | Abandoned cart |
|---|---|---|
| Customer | `customer_name`, `contact_name` | `customer_name`, `visitor_name` |
| Email | `email`, `contact_email` | `email`, `customer_email` |
| Plan | `plan_name`, `product_name` | `plan_name`, `product` |
| `lost_value` | `amount`, `total`, `plan_price` | `cart_value`, `cart_total`, `amount` |
| Event date | `date`, `lost_date`, `created_time` | `created_time`, `abandoned_date` |
| Reason | `error_reason`, `reason`, `gateway_error_message` | — |

Non-numeric `lost_value` → 0 and note it; unparseable date → treat as `recent` and note it. The same email in both sources → list it once, as an abandoned cart.

### 3. Pick the action

- **Value tier**: first entry in `value_tiers` where `lost_value` ≥ `min` (if set) and < `max` (if set). **Recency tier**: same with `recency_tiers` `min_days` / `max_days` on `days_since`.
- Walk `lost_opportunity_matrix` or `abandoned_cart_matrix` (by source) top to bottom. A rule's `match` is an AND of `value` and `recency` (tier names); an omitted field means any; `match: {}` is the catch-all. The first match wins: take its `action`, `params`, `rationale` and position (rule #, from 1).
- No rule matched → `human_outreach` and flag "matrix has no catch-all rule".
- Actions: `human_outreach`, `email_with_discount`, `email_reminder`, `email_sequence`, `accept`; flag any other name.

### 4. Show the proposals

```
Signup recovery · <organization> (<mode>) · <from> → <to> · propose-only, nothing sent or changed
Lost opportunities: <n> · <currency> <value>
Abandoned carts: <n> · <currency> <value>
Actions: sales call <a> · discount email <b> · reminder <c> · sequence <d> · let go <e>
```

Then abandoned carts first, then lost opportunities, each grouped by action (sales calls first), largest value first, one numbered block per row:

```
1. <customer or email> · <plan> · <currency> <lost_value> · <days_since> days ago
   <reason, for lost opportunities> · <value tier> / <recency tier>
   Action: <action + params, e.g. "Sales call within 4 hours" or "15% off, expires in 48 hours"> · rule #<n>: <rationale>
```

Past 25 rows per source, show the 25 largest and the rest as counts per action. End with notes:
- More than half the rows are sales calls → the value tiers may need tuning in `config/recovery-matrix.yaml`.
- All rows `accept` → a healthy sign.
- Lost opportunities share one error reason (more than half) → it is a checkout or gateway problem to fix, not a lead problem; name it.
- Abandoned cart tracking off → "Turn it on: Settings → Hosted Payment Pages → More → Enable Tracking."

### 5. Approve

Ask the user to approve, change or reject each action (`Approve all` · `Choose` · `Not now`; in Claude Code use `AskUserQuestion`), then list the approved ones as a checklist: sales calls for Sales, emails for Marketing (check the coupon exists in Zoho Billing before promising a discount). Do not send or create anything. Suggest re-running in 48 hours to drop anyone who signed up.

## Rules

- Only Zoho Billing data from this conversation; if a call fails, say so and skip that source.
- Emails are shown only so the team can contact the lead; never send them anywhere else.
- Do not add amounts in different currencies.

## Known limits

Needs hosted checkout pages to have data. Lost opportunities returns its whole list in one call; field names in step 2 are candidates (not seen on real rows). The matrix walk is applied by Claude from the YAML; no script is needed.
