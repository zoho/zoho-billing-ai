# Business performance: no subscriptions (Step 2B)

Read this only when Step 2.1 finds no subscriptions (`active_customers` 0 every month and no activations). "Item 4/5/6/7" means the numbered reports in SKILL.md Step 2.

Use full calendar months (plus this month to date).
1. **Sales per month:** item 5, one call per month (`from_date`/`to_date` = that month).
2. **Top items:** `ZohoBilling_Get_Sales_by_Item_Report` with item 5's arguments plus `"sort_column": "amount", "sort_order": "D"` and `"response_option": 1`. Rows under `sales_by_item[0].sales`: `item_name`, `quantity_sold`, `amount`; top 5. None → skip.
3. Items 4, 6 and 7 as in SKILL.md.

Show a one-line verdict, a `Month | Invoices | Billed` table, then:
> **Collected:** <collected> (<collected ÷ billed>% of billed) · <unused> received but not applied
> **Money owed:** <total> · <overdue> overdue · <90+> over 90 days (<90+ ÷ overdue>% of overdue)

Then top 5 customers and items as numbered lines and 3 findings (sales trend over full months; collected < 70% of billed → **"Who owes me the most?"** with `/collections-agent:chase-overdue-invoices`; a customer > 30%; unapplied payments → apply them). If customers are billed repeatedly, add: "Repeat customers could move to a plan that bills automatically."
