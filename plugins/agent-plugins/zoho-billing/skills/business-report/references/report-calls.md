# Business report: the calls

Used by business-report, Stage 1, step 2. Run them side by side.

`<P>` = `"from_date": "<period start>", "to_date": "<period end>"`; `<C>` = the comparison period. Every call has `organization_id` and `"page": 1` in `query_params`.

| # | Tool: report | `query_params` (complete) | Read |
|---|---|---|---|
| 1 | `ZohoBilling_Get_Sales_Summary_Report`: sales billed, per month and comparison | `"filter_by": "TransactionDate.CustomDate", <month>, "group_by": [{"field": "none", "group": "report"}], "per_page": 25, "response_option": 3`, once per month of `<P>` and once for `<C>` | `page_context.sum_columns`: `total_sales`, `total_sales_with_tax`, `invoice_count`, `total_tax_amount` |
| 2 | `ZohoBilling_Get_Customer_Payments_Report`: collected, per month and comparison | as 1 with `"filter_by": "PaymentDate.CustomDate"` | `sum_columns.bcy_amount` (collected), `bcy_unused_amount` (received, not applied), `page_context.total` |
| 3 | `ZohoBilling_Get_Refund_History_Report`: refunds | `"filter_by": "RefundDate.CustomDate", <P>, "group_by": [{"field": "none", "group": "report"}], "per_page": 25, "response_option": 3` | `sum_columns.bcy_amount`, `page_context.total` |
| 4 | `ZohoBilling_Get_Sales_by_Customer_Report`: top customers | `"filter_by": "TransactionDate.CustomDate", <P>, "sort_column": "sales", "sort_order": "D", "per_page": 25, "response_option": 1` | `sales[]`: `customer_name`, `count`, `sales` (base currency, net of credit notes); total `sum_columns.sales` |
| 5 | `ZohoBilling_Get_Sales_by_Item_Report`: items sold | as 4 with `"sort_column": "amount", "group_by": [{"field": "none", "group": "report"}]` | `sales_by_item[0].sales[]`: `item_name`, `quantity_sold`, `amount` |
| 6 | `ZohoBilling_Get_Sales_by_Plan_Report`: plans sold (subscriptions only) | as 4 with `"sort_column": "amount"` | `sales[]`: `plan_name`, `quantity`, `amount` |
| 7 | `ZohoBilling_Get_Days_Sales_Outstanding_Report`: DSO | `"filter_by": "PreviousQuarter"` (`PreviousMonth` / `PreviousYear`); no dates | `data.kpi_details.kpi_value` (days). Use only if `data.days_sales_outstanding[].date` months match the period, else skip and say the report covers calendar periods |
| 8 | `ZohoBilling_Get_AR_Aging_Summary_Report`: money owed **as of period end** | `"filter_by": "InvoiceDate.CustomDate", "from_date": "<period end − 10 years + 1 day>", "to_date": "<period end>", "aging_by": "invoiceduedate", "interval_type": "days", "interval_range": 30, "number_of_columns": 4, "is_new_flow": false, "entity_list": "invoice", "show_by": "overdueamount", "report_by": "customer", "group_by": "none", "sort_column": "total", "sort_order": "D", "per_page": 25, "response_option": 1` | `page_context.as_of_date`; `sum_columns`: `total`, `current` (not yet due), `intervals[]` (`days_1-30` … `days_above-90`); top 5 of `invoice.group_list[0].group_list[]` by `overdue` (`name`, `overdue`) |
| 9 | `ZohoBilling_Get_Expenses_by_Category_Report`: expenses | `"filter_by": "ExpenseDate.CustomDate", <P>, "per_page": 200, "response_option": 1` | `expense[]`: `account_name`, `expense_count`, `amount`; total `sum_columns.amount` |
| 10 | `ZohoBilling_Get_Active_Customers_Report`, `ZohoBilling_Get_MRR_Report`, `ZohoBilling_Get_Churn_Breakdown_Report`: subscriptions | `"filter_by": "SubscriptionDate.CustomDate", <P>, "group_by": [{"field": "month_start_time", "group": "report"}]` for Active Customers, MRR and Churn Breakdown | Active: `data.active_customers_breakdown[]` (`activations`, `cancellations`, `active_customers`). MRR: `data.growth_mrr[]` (`previous_mrr`, `new_mrr`, `expansion_mrr`, `contradiction_mrr`, `churn_mrr`, `net_new`, `net_mrr`). Churn: `data.churn_breakdown` [voluntary %, involuntary %], `data.comparison_total` |
| 11 | `ZohoBilling_Get_Credit_Note_Details_Report`: credit notes issued | `"filter_by": "CreditNotesDate.CustomDate", <P>, "group_by": [{"field": "none", "group": "report"}], "per_page": 25, "response_option": 3`, and once for `<C>` | `sum_columns.bcy_total` (issued), `bcy_balance` (not yet used), `page_context.total` |
| 12 | `ZohoBilling_Get_Bad_Debt_Report`: written off | `"filter_by": "WriteOffDate.CustomDate", <P>, "per_page": 25, "response_option": 3` | `sum_columns.writeoff_bcyamount`, `page_context.total` |
| 13 | `ZohoBilling_Get_Recognized_Revenue_Report`: revenue earned (accrual) | `"filter_by": "SubscriptionDate.CustomDate", <P>` (no `page`) | `recognized_revenue.recognized_revenue_breakdown[]` per month: `recognized_revenue`, `current_revenue`, `previous_deferred_revenue` |
| 14 | `ZohoBilling_Get_Net_Revenue_Retention_Rate_Report`: NRR and GRR (subscriptions only) | `"filter_by": "SubscriptionDate.LastTwelveMonths", "group_by": [{"field": "month_start_time", "group": "report"}]` (no `page`) | `data.net_revenue_retention_rate_breakdown[]` for the period's months: `net_revenue_retention_rate`, `gross_revenue_retention_rate`; `data.kpi_details` (latest, with YoY) |
| 15 | Comparison columns (`<C>` and `<Y>`) | 3, 12 and 13 once each with `<C>` dates; 1, 2, 3, 11, 12 and 13 once each with `<Y>` dates | as each row |

Notes:
- Run 10 first: if `active_customers` and `activations` are 0 in every month, the business has no subscriptions; skip 6 and the subscription parts and say so in one line.
- 8: keep exactly; `is_new_flow: true` ages from the invoice date, and the range cannot exceed 10 years. It is a **position on one date**, not activity in the period.
- 9 empty → expenses are not recorded in Zoho Billing; say so once, never show 0 as a finding.
- 10 MRR: each month's `previous_mrr` must equal the prior month's `net_mrr`; a gap above `mrr_continuity_tolerance` (`config/report-checks.yaml` ([../../config/report-checks.yaml](../../../config/report-checks.yaml))) → a ⚠ line naming the months and the gap, and growth across it is approximate.
- 7 DSO cross-check: also work out owed at period end (8, `total`) ÷ billed in the period (1, with tax) × days in the period. If Zoho's DSO and this differ by more than `dso_cross_check_factor`, show both with "⚠ Zoho's DSO and owed ÷ sales disagree" and base the verdict on the higher one. Zoho's DSO of 0 for a month with money owed is never shown as 0 days.
- A failed report → say which and why, continue with the rest; never fill it in.
- 11–13 tested live 2026-12 (test organization): credit notes can exceed sales billed in a quarter and recognized revenue was negative every month. Show them, never only gross billing.
- 13 negative → "credit notes and refunds exceeded new revenue in <month>"; never show it as growth.
- 14: no subscriptions → skip.
- 15: the net revenue table needs every row for `<C>` and `<Y>`; a cell is "—" only when its call failed or the period is before `account_created_date`, and the note says which.
- Every call above has `organization_id` in `query_params`; `<Y>` = the same dates one year earlier.
