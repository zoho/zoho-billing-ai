# Invoices at risk of write-off (Step 7)

Read only when the user asks about bad debt, write-off risk or "which invoices won't get paid". Read-only and propose-only: never create credit notes, write off invoices or contact customers from this step.

## Fetch (in parallel)

1. Reuse the Step 2b `ZohoBilling_Get_AR_Aging_Details_Report` reply if this conversation already has it; else call it with the arguments in [overdue-invoice-list.md](overdue-invoice-list.md). Use invoices in the `days_61-90` and `days_above-90` buckets (`interval`), plus `days_31-60` invoices of customers with payment failures. Each invoice: `transaction_number`, `customer_id`, `customer_name`, `amount`, `balance`, `currency_code`, `age` (days overdue).
2. `ZohoBilling_Get_Payment_Failures_Report`, last 90 days (`payments[]`; count failures per customer). Empty for businesses without card payments or subscriptions: score without it and say so in one line.
```json
{"query_params": {"organization_id": "<organization_id>", "from_date": "<today-90d>", "to_date": "<today>", "page": 1, "per_page": 200}}
```
3. `ZohoBilling_Get_Bad_Debt_Report`, written off this year (totals only: `page_context.sum_columns.writeoff_bcyamount`, `page_context.total`):
```json
{"query_params": {"organization_id": "<organization_id>", "filter_by": "WriteOffDate.ThisYear", "page": 1, "per_page": 25, "response_option": 3}}
```

## Risk score (higher = closer to write-off)

| Signal | Points |
|---|---|
| 90+ days overdue | +40 |
| 61-90 days overdue | +20 |
| 2+ payment failures for the customer in 90 days | +20 |
| 1 payment failure | +10 |
| Partly paid (`balance` < `amount`) | −15 |

Show invoices scoring ≥ 40 (High ≥ 50, else Medium). Save window ≈ 90 − `age` days (≤ 0: "Closing").

## Output

```
Write-off risk: <organization> · <date>
Written off this year: <currency> <amount> (<n> invoices)
At risk: <currency> <sum> across <N> invoices
 # | Customer | Invoice | Balance | Days · Risk · Save window
```
Save action per invoice (propose-only): High → call the customer, offer a payment plan or partial settlement; Medium → payment plan or a new due date. Offer to draft reminders for these customers (Step 4). Group by `currency_code` if mixed; none at risk → "No invoices at high write-off risk."
