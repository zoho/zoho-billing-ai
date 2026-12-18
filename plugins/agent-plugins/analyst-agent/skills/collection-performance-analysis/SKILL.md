---
name: collection-performance-analysis
description: >-
  Internal analyst-agent step: month-to-date vs the same days last month for
  payments, refunds, payment failures and renewal failures. Run by business-health-orchestrator.
user-invocable: false
---

# Collection Performance Analysis

Read-only. CP = current period, PP = prior period.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 0 |
| `ZohoBilling_Get_Customer_Payments_Report` | Read | 1 |
| `ZohoBilling_Get_Refund_History_Report` | Read | 1 |
| `ZohoBilling_Get_Payment_Failures_Report` | Read | 1 |
| `ZohoBilling_Get_Renewal_Failure_Report` | Read | 1 |
| `ZohoBilling_Get_Invoice_Details_Report` | Read | 2 (standalone only) |

## Calling Zoho Billing

Tools are named `ZohoBilling_<Name>`; each JSON below is that tool's `arguments`.

- If `ZohoMCP_executeTool` is available (Zoho Billing connector), call it with `{"body": {"service_name": "ZohoBilling", "tool_name": "<tool>", "arguments": <JSON>}}`.
- Otherwise call the tool by name (custom Zoho MCP server; the client may add a prefix such as `mcp__<server>__`) with the same JSON.
- If neither works for a tool in the Tools table, stop and name the missing tools. Never substitute another tool.
- Load deferred tools with one ToolSearch call. Skip discovery (`ZohoMCP_listTools`, `ZohoMCP_getSchema`) except to fetch one tool's schema after a call is rejected for its arguments.

## Step 0 — Setup

Same as sales-performance-analysis Step 0: use the org and windows the
orchestrator passed; standalone, `ZohoBilling_List_all_Organizations` (named
org, else `is_default_org: true`) and CP = 1st of this month → today, PP = same
days last month (capped at month end), confirmed once.

## Step 1 — Fetch (7 calls in one turn)

Payments and refunds: CP, then the same JSON with `lm_start`–`lm_end` for PP.
Only `filter_by` differs:

```json
{"query_params": {"organization_id": "<org_id>", "filter_by": "PaymentDate.CustomDate", "from_date": "<cm_start>", "to_date": "<cm_end>", "group_by": [{"field": "none", "group": "report"}], "page": 1, "per_page": 100}}
```

Payment failures (CP and PP) take no `filter_by` or `group_by`:

```json
{"query_params": {"organization_id": "<org_id>", "from_date": "<cm_start>", "to_date": "<cm_end>", "page": 1, "per_page": 100}}
```

Renewal failures: CP only, the first shape with `SubscriptionDate.CustomDate`.

| Tool | `filter_by` | Rows at | Fields used |
|---|---|---|---|
| `ZohoBilling_Get_Customer_Payments_Report` | `PaymentDate.CustomDate` | `customer_payments[0].customerpayments` | `bcy_amount`, `customer_name`, `type` |
| `ZohoBilling_Get_Refund_History_Report` | `RefundDate.CustomDate` | `refund_history` | `bcy_amount`, `customer_name`, `description` |
| `ZohoBilling_Get_Payment_Failures_Report` | — | `payments` | amount, customer, failure reason |
| `ZohoBilling_Get_Renewal_Failure_Report` | `SubscriptionDate.CustomDate` | `renewal_failure_details` | `customer_name`, `subscription_number`, `invoice_amount`, `error_msg`, `renewal_failed_date` |

No period totals: page while `page_context.has_more_page` and sum rows (`bcy_*` fields).

## Step 2 — Compute

| Metric | Formula |
|---|---|
| Total collected | Σ payment `bcy_amount`; count = rows |
| Avg payment | total / count |
| Collection efficiency | collected / gross invoiced × 100 |
| Refunds | Σ refund `bcy_amount`; count = rows |
| Refund rate | refunds / collected × 100 |
| Failure rate | failed / (failed + payment count) × 100 |
| Net collected | collected − refunds |
| MoM Δ | CP − PP (%, or pp for rates) |

**Gross invoiced**: from the orchestrator (`gross_invoiced_cp/pp`). Standalone,
call `ZohoBilling_Get_Invoice_Details_Report` for both windows with the first
shape and `filter_by: InvoiceDate.CustomDate`, and sum `bcy_total` from
`invoice_details[0].invoices` across all pages. Efficiency > 100% means
prepayments or credits — flag, not an error.

- **Refunds**: top 3 customers by amount; most common `description` if filled.
- **Failures**: top 3 reasons by count; customers with > 1 failure in CP (card update needed).
- **Renewal failures (CP)**: count, Σ `invoice_amount` at risk, top 5 customers (next month's involuntary churn if unresolved).

## Step 3 — Output

```markdown
## Collection Performance — <period_label_cm> vs <period_label_lm>

### Collections Summary
| Metric | <PP> | <CP> | Δ |
|---|---|---|---|
| Total collected | | | |
| Refunds issued | | | |
| Net collected | | | |
| Collection efficiency | | | |
| Payment count | | | |
| Avg payment value | | | |

**Collections MoM: <direction and magnitude in plain English>**

### Payment Failures
| Metric | <PP> | <CP> | Δ |  (failed attempts, failure rate, failed amount)
Top reasons (CP): … · Repeated failures: N customers — card update

### Refund Breakdown
- CP: $X across N refunds (N% of collected) · PP: … · Top refunded: …

### Renewal Failures — Forward-Looking
- N failures · $X at risk · Top 5: <customer> ($X), …
```

## Output contract (for orchestrator)

```json
{
  "pillar": "collections",
  "metrics": {
    "total_collected_cp": 0, "total_collected_pp": 0, "mom_collections_pct": 0,
    "collection_efficiency_cp_pct": 0, "collection_efficiency_pp_pct": 0,
    "refund_rate_cp_pct": 0, "refund_rate_pp_pct": 0,
    "payment_failure_rate_cp_pct": 0, "payment_failure_rate_pp_pct": 0,
    "net_collected_cp": 0, "renewal_failures_amount_at_risk": 0
  },
  "repeated_failure_customers": [{"name": "", "failures": 0}],
  "renewal_failures": [{"customer": "", "amount": 0}],
  "flags": []
}
```

## Edge cases

- Zero payments: re-check the window, then state it plainly.
- No refunds / no failures: skip the section; rate = 0.
- Prior month shorter than today's day: note the truncation once.
