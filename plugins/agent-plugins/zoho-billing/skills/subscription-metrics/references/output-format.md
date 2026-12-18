# Subscription Metrics — MRR Output Format

```
MRR Waterfall — May 2026 vs Apr 2026
──────────────────────────────────────────────────────────────
Component          May 2026      Apr 2026          Δ        Δ%
──────────────────────────────────────────────────────────────
Previous MRR      $142,300      $138,100       +$4,200    +3.0%
  + New            +$18,500      +$16,200       +$2,300   +14.2%
  + Expansion       +$6,200       +$5,100       +$1,100   +21.6%
  + Reactivation    +$1,400          +$800         +$600  +75.0%
  − Contraction     −$4,100       −$3,600         −$500   +13.9%
  − Churn           −$9,800      −$14,200       +$4,400   −31.0%
──────────────────────────────────────────────────────────────
Net MRR           $154,500      $142,300      +$12,200    +8.6%
──────────────────────────────────────────────────────────────

Quick ratio: 1.8 (prior 1.3) · 🟠 Leaky · accelerating
Health: 🟢 Green — net positive, New ($18.5k) > Churn ($9.8k)
Biggest driver: New +$18.5k · Biggest drag: Churn −$9.8k
```

## Health

| Condition | Call |
|---|---|
| Net MRR change positive AND New ≥ Churn | 🟢 Green |
| Net MRR change positive BUT Churn > New (expansion carrying growth) | 🟡 Yellow |
| Net MRR change negative OR Churn > New + Expansion | 🔴 Red |

## Discount gap (only when gross MRR > net MRR by more than 20%)

```
⚠ Discount leakage: Gross MRR ($X) exceeds Net MRR ($Y) by Z%. Review long-running coupons.
```
