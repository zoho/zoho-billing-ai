# Discount analysis

Read only when the user asks how discounts affect winning ("what discount wins deals?", "does discounting help?", "what price should I give?"). Read-only. The organization is already chosen (Step 1); `<org>` is its `organization_id`.

Limits: `config/selling-rules.yaml` ([../../../config/selling-rules.yaml](../../../config/selling-rules.yaml)), section `discount_analysis`; never hardcode them. If the file is missing, use 365 days, 100 quotes, bands 0 / 1–10 / 11–20 / 21–30 / over 30%, and 30 quotes per band.

## 1. Decided quotes

`<from>` = today − `lookback_days`. Four `ZohoBilling_List_all_Quotes` calls side by side, `<status>` = `accepted`, `invoiced`, `declined`, `expired`:

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "query_params": {"status": "<status>", "date_start": "<from>", "date_end": "<today>", "sort_column": "date", "sort_order": "D", "page": 1, "per_page": 200}}
```

Keep `estimate_id`, `estimate_number`, `customer_id`, `customer_name`, `total`, `currency_code`, `status`. Won = `accepted` or `invoiced`; lost = `declined` or `expired`. Newest first, read at most `max_quotes_read` in all; say how many were left out.

## 2. Discount per quote

One `ZohoBilling_Get_a_Quote` per kept quote, in batches of four (tested live 2026-12):

```json
{"headers": {"X-com-zoho-subscriptions-organizationid": "<org>"}, "path_variables": {"estimate_id": "<estimate_id>"}}
```

From `estimate`: list price = Σ `line_items[].rate` × `quantity`; net = `sub_total` − `discount_total`. Discount % = (list − net) ÷ list × 100, one decimal. List 0 → skip the quote. This counts line discounts and the quote-level discount together; coupons applied later on the subscription are not on the quote.

## 3. Bands

Put each quote in the first band of `bands_pct` its discount fits (upper bound inclusive; 0 is its own band). Per band: decided quotes, won, **win rate** = won ÷ decided, list value of won quotes, **revenue given up** = Σ (list − net) of won quotes, average discount of won quotes.

A band with fewer than `min_quotes_per_band` decided quotes: show it, mark "too few to trust", and leave it out of every comparison.

## 4. Show it

> **<organization>: discounts on <n> decided quotes since <from>** (won <w> · lost <l>)

| Discount | Quotes | Win rate | Given up | Avg discount |
|---|---|---|---|---|
| None | 42 | 55% | 0 | 0% |
| 11–20% | 37 | 78% | 1,20,000 | 18% |

Then the step between each pair of neighbouring trusted bands, in exact numbers: "Going from <band> to <band>: win rate +<x> points (<a>% → <b>%), revenue given up per won quote +<amount> (+<y>% of list)." Name a band where the win rate stops rising or falls: "More than <band> did not win more deals."

Then one line of caution, always: "This shows what happened with past quotes, not that the discount caused the win: bigger deals, plans and customers differ."

Not enough decided quotes in any band: "Not enough decided quotes to compare discounts (each band needs <min_quotes_per_band>). Win rate overall: <x>% on <n> quotes."

## 5. Customer value for waiting quotes (when asked "which quotes matter most?")

`ZohoBilling_Get_Sales_by_Customer_Report`, last 12 months, the sales-analysis shape:

```json
{"query_params": {"organization_id": "<org>", "filter_by": "TransactionDate.CustomDate", "from_date": "<today − 365>", "to_date": "<today>", "sort_column": "sales", "sort_order": "D", "page": 1, "per_page": 200, "response_option": 1}}
```

Rows `sales[]`: `customer_id`, `sales`. In the Step 3 table, add "Billed <amount> last 12 months" to the next step of each waiting quote whose customer has sales; a quote from a top-10 customer by `sales` goes first within its priority.

## Rules

- Shows past discounts; never proposes a discount for a specific quote and never puts one in a follow-up email.
- Amounts in the base currency only when every quote shares it; else group by `currency_code` and never add across currencies.
