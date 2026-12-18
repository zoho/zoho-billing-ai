# Overdue invoice list (Step 2b)

Read only when the user asks which invoices are overdue (argument `invoices`, or the "which invoices are overdue" shortcut).

`ZohoBilling_Get_AR_Aging_Details_Report`, same arguments as the summary call minus `report_by`, `show_by` and `sort_column`/`sort_order`, plus `"sort_column": "balance", "sort_order": "D", "per_page": 200` (`response_option` 3 fails on both aging reports). Rows: `invoiceaging.group_list[0].group_list[]` (one per age bucket, oldest first, `name` e.g. "61 - 90 Days"), each with `group_list[]` invoices: `transaction_number`, `customer_name`, `customer_id`, `due_date`, `age` (days overdue), `balance`, `currency_code`, `status` (`sent` in "Current" = not yet due). Total: `page_context.sum_columns.balance`. Paginate while `has_more_page`; over 50 invoices → show the 50 largest and say how many more.

Show `# | Invoice | Customer | Balance | Days` by bucket, oldest first; flag the 90+ bucket if over 20% of the overdue total.
