---
name: subscription-growth-analysis
description: >-
  Internal analyst-agent step: month-to-date vs the same days last month for MRR,
  churn, net growth and product/country mix. Run by business-health-orchestrator.
user-invocable: false
---

# Subscription Growth Analysis

Read-only. CP = current period, PP = prior period.

## Tools

| Tool | Read/Write | Step |
|---|---|---|
| `ZohoBilling_List_all_Organizations` | Read | 0 |
| `ZohoBilling_Get_Subscriptions_Summary_Report` | Read | 1 |
| `ZohoBilling_Get_MRR_Report` | Read | 1 |
| `ZohoBilling_Get_Productwise_Activations_Report` | Read | 1 |
| `ZohoBilling_Get_Productwise_Cancellations_Report` | Read | 1 |
| `ZohoBilling_Get_Countrywise_Activations_Report` | Read | 1 |
| `ZohoBilling_Get_Countrywise_Cancellations_Report` | Read | 1 |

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

## Step 1 — Fetch (11 calls in one turn)

Summary and MRR:

```json
{"query_params": {"organization_id": "<org_id>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<cm_start>", "to_date": "<cm_end>", "group_by": [{"field": "month_start_time", "group": "report"}]}}
```

Product- and country-wise reports:

```json
{"query_params": {"organization_id": "<org_id>", "filter_by": "SubscriptionDate.CustomDate", "from_date": "<cm_start>", "to_date": "<cm_end>", "group_by": [{"field": "month_start_time", "group": "report"}], "sort_column": "total", "sort_order": "D", "page": 1, "per_page": 100}}
```

Each report: CP, then again with `lm_start`–`lm_end` for PP. MRR: **once**, `lm_start` to `cm_end` (one row per month).

| Tool | Read from `data` |
|---|---|
| `ZohoBilling_Get_Subscriptions_Summary_Report` | `rows[0]`: `activations`, `cancellations`, `customers`, `churn_percentage`, `signups` |
| `ZohoBilling_Get_MRR_Report` | `net_mrr[]` (`value` per month) and `growth_mrr[]`: `new_mrr`, `expansion_mrr`, `reactivation_mrr`, `contradiction_mrr` (contraction), `churn_mrr`, `net_new`, `previous_mrr` |
| `..._Productwise_Activations_Report` / `..._Countrywise_Activations_Report` | `activations[]`: `name`, `total` |
| `..._Productwise_Cancellations_Report` / `..._Countrywise_Cancellations_Report` | `cancellations[]`: `name`, `total` |

Page while `page_context.has_more_page` is true.

## Step 2 — Compute

MRR_PP = first `net_mrr` row, MRR_CP = last row (label it month-to-date).

| Metric | Formula |
|---|---|
| Active customers | summary `customers` (CP, PP) |
| MRR Δ | MRR_CP − MRR_PP (abs, %) |
| ARPU | MRR / active customers |
| Activations, cancellations | summary `activations`, `cancellations` |
| Net growth | activations − cancellations |
| Period churn | cancellations_CP / customers_PP × 100 — label "N-day window", not monthly |

- **MRR decomposition (CP)**: CP row of `growth_mrr`: New, Expansion, Reactivation, Contraction, Churned, Net. All zero → skip; don't estimate.
- **Products**: top 10 by CP activations: activations and cancellations CP/PP, net CP/PP, MoM net Δ. Top-product concentration = product_1 / total activations × 100. Flag net-negative products, > 20% MoM activation drop, products new in CP.
- **Countries**: same, top 10 by CP activity (activations + cancellations). Flag shrinking markets, new countries, "Others" > 15% (no address).

## Step 3 — Output

```markdown
## Subscription Growth — <period_label_cm> vs <period_label_lm>

### Key Metrics
| Metric | <PP> | <CP> | Δ |
|---|---|---|---|
| Active customers | | | |
| MRR | | | |
| ARPU | | | |
| Activations | | | |
| Cancellations | | | |
| Net growth | | | |
| Period churn rate | | | |

**MRR: <direction and magnitude>. Net growth: <direction and magnitude>.**

### MRR Decomposition (CP)
| New | Expansion | Reactivation | Contraction | Churned | **Net** |

### Product Performance (Top 10 by CP Activations)
| Product | Act PP | Act CP | Can CP | Net CP | MoM Net Δ |
_Top-product concentration: N% from "<product>"_

### Country Performance (Top 10 by CP Activity)
(same columns) · Growing: … · Shrinking: …
```

## Output contract (for orchestrator)

```json
{
  "pillar": "subscriptions",
  "metrics": {
    "active_subs_cp": 0, "active_subs_pp": 0,
    "mrr_cp": 0, "mrr_pp": 0, "mom_mrr_pct": 0,
    "activations_cp": 0, "activations_pp": 0, "cancellations_cp": 0,
    "net_growth_cp": 0, "net_growth_pp": 0, "period_churn_rate_cp_pct": 0,
    "arpu_cp": 0, "arpu_pp": 0,
    "top_product_concentration_pct": 0, "top_country_concentration_pct": 0
  },
  "mrr_decomposition": {"new": 0, "expansion": 0, "reactivation": 0, "contraction": 0, "churned": 0, "net": 0},
  "top_products": [{"name": "", "activations_cp": 0, "net_cp": 0, "net_pp": 0}],
  "top_countries": [{"name": "", "activations_cp": 0, "net_cp": 0, "net_pp": 0}],
  "flags": []
}
```

## Edge cases

- New org: PP empty; analyse CP only and say so. New product/country: label "new", no Δ%.
- Churn > 100%: denominator is wrong; warn and skip churn.
- Free plans: MRR 0; exclude from ARPU, count separately.
