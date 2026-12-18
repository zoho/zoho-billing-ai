---
name: sales-performance-analysis
description: >-
  Internal analyst-agent step: month-to-date vs the same days last month for
  invoices, credit notes, sales by item and by plan. Run by business-health-orchestrator.
user-invocable: false
---

# Sales Performance Analysis

Read-only. CP = current period, PP = prior period.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 0 |
| `ZohoBilling_Get_Invoice_Details_Report` | Read | 1 |
| `ZohoBilling_Get_Credit_Note_Details_Report` | Read | 1 |
| `ZohoBilling_Get_Sales_by_Item_Report` | Read | 1 |
| `ZohoBilling_Get_Sales_by_Plan_Report` | Read | 1 |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Step 0 — Setup

Use the org and windows the orchestrator passed, without asking. Standalone: call
`ZohoBilling_List_all_Organizations` (no arguments); use the named org, else
`is_default_org: true`; state name and `mode` in one line. Windows:

```
cm_start = 1st of current month      cm_end = today
lm_start = 1st of prior month        lm_end = same day number in prior month
                                     (capped at the prior month's last day)
period_label_cm = "May 1–19"         period_label_lm = "April 1–19"
```

Standalone, confirm once: "Comparing **May 1–19** vs **April 1–19**. Want
different dates?" Warn if custom windows differ in length.

## Step 1 — Fetch (8 calls in one turn)

Each report is called twice: CP (`cm_start`–`cm_end`) and the same JSON with
`lm_start`–`lm_end` for PP.

Invoice details, credit notes, sales by item share one shape — only `filter_by` differs:

```json
{"query_params": {"organization_id": "<org_id>", "filter_by": "InvoiceDate.CustomDate", "from_date": "<cm_start>", "to_date": "<cm_end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 100}}
```

| Tool | `filter_by` | Rows at | Fields used |
|---|---|---|---|
| `ZohoBilling_Get_Invoice_Details_Report` | `InvoiceDate.CustomDate` | `invoice_details[0].invoices` | `bcy_total`, `bcy_balance`, `status`, `customer_name` |
| `ZohoBilling_Get_Credit_Note_Details_Report` | `CreditNotesDate.CustomDate` | `creditnote_details[0].creditnotes` | `bcy_total`, `customer_name` |
| `ZohoBilling_Get_Sales_by_Item_Report` | `TransactionDate.CustomDate` | `sales_by_item[0].sales` | `item_name`, `quantity_sold`, `amount` |

Sales by plan takes no `group_by`:

```json
{"query_params": {"organization_id": "<org_id>", "filter_by": "TransactionDate.CustomDate", "from_date": "<cm_start>", "to_date": "<cm_end>", "page": 1, "per_page": 100}}
```

Rows at `sales[]`: `plan_name`, `quantity`, `amount`.

No period totals: page while `page_context.has_more_page` and sum rows (`bcy_*`
fields). Cap invoice details at 10 pages per period; say so if hit. Rank items and
plans by `amount`.

## Step 2 — Compute

| Metric | Formula |
|---|---|
| Gross invoiced | Σ invoice `bcy_total` |
| Credit notes | Σ credit note `bcy_total` |
| Net revenue | gross − credit notes |
| Credit note ratio | credit notes / gross × 100 |
| Invoice count, avg deal size | row count; gross / count |
| MoM Δ | CP − PP, and (CP − PP) / PP × 100 |

- **Top items / top plans** (top 10 by CP `amount`): name, quantity, revenue, % of CP gross, PP revenue, Δ. Call out new entries, drop-outs from the PP top 10, the biggest swing. Top-item concentration = item_1 / gross_CP × 100; > 60% = diversification risk.
- **Credit notes**: count and average CP vs PP; flag any customer > 20% of CP credit notes.
- **Invoice health (CP)**: `status: overdue` count and Σ `bcy_balance`; draft count; flag overdue > 10% of gross_CP.

## Step 3 — Output

```markdown
## Sales Performance — <period_label_cm> vs <period_label_lm>

### Revenue Summary
| Metric | <PP> | <CP> | Δ |
|---|---|---|---|
| Gross invoiced | | | |
| Credit notes | | | |
| Net revenue | | | |
| Invoice count | | | |
| Avg deal size | | | |
| Credit note ratio | | | |

**Net revenue: <direction and magnitude in plain English>**

### Top 10 Items
| Rank | Item | PP Revenue | CP Revenue | Δ | Δ% |
_Top-item concentration: N% from "<item>"_

### Top 10 Plans
(same columns)

### Credit Notes
- CP: $X across N notes (N% of gross) · PP: $Y across M notes
### Invoice Health (CP)
- Overdue: N invoices · $X outstanding · Draft: N
```

No green/amber/red scoring.

## Output contract (for orchestrator)

```json
{
  "pillar": "revenue",
  "period_label_cm": "May 1–19", "period_label_lm": "April 1–19",
  "metrics": {
    "gross_invoiced_cp": 0, "gross_invoiced_pp": 0, "mom_gross_pct": 0,
    "credit_notes_cp": 0, "credit_note_ratio_cp_pct": 0,
    "net_revenue_cp": 0, "net_revenue_pp": 0, "mom_net_revenue_pct": 0,
    "invoice_count_cp": 0, "avg_deal_size_cp": 0, "top_item_concentration_pct": 0
  },
  "top_items": [{"name": "", "revenue_cp": 0, "revenue_pp": 0, "delta_pct": 0}],
  "top_plans": [{"name": "", "revenue_cp": 0, "revenue_pp": 0, "delta_pct": 0}],
  "flags": []
}
```

## Edge cases

- Day 1: both windows are single days; say so. Prior month shorter: note the cap once.
- Zero invoices / no credit notes: state it; credit note ratio = 0.
