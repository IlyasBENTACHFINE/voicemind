# VoiceMind — Financial Simulation

> **Planning model, not a forecast.** All inputs are assumptions. Prices are hypotheses that have not been validated with users; AI and infrastructure prices change and must be re-verified. The $5k–$10k MRR figure is a business target, never a guaranteed outcome. Regenerate with `python3 scripts/financial_simulation.py`.

## Assumptions

| Input | Value |
|---|---|
| Monthly / annual price (hypothesis) | $5.99 / $39.99 |
| Payers choosing annual | 40% |
| Recognized monthly revenue per payer (annual ÷ 12) | $4.93 |
| Store commission (base / sensitivity) | 15% / 30% |
| Speech-to-text | $0.006/audio minute |
| LLM | $0.5/M input, $2.0/M output tokens; 1500 in + 350 out per extraction ≈ $0.00 |
| Free MAU usage | 5 recordings × 25 s + 4 text → AI ≈ $0.03/month |
| Pro usage | 45 recordings × 50 s + 15 text → AI ≈ $0.31/month |
| Infrastructure | tiered by MAU: ≤1,000: $25, ≤10,000: $75, ≤50,000: $300, ≤100,000: $650; + $25 fixed |
| RevenueCat | free below $2,500 MTR, then 1% (verify current terms) |
| Not modelled | VAT/sales tax (stores remit it; prices may be tax-inclusive), refunds, churn, trials, marketing spend, salaries, income tax, currency effects, regional price tiers |

"Users" means monthly active users. Worst case for cost: the Free plan's hard caps (10 recordings × 60 s) bound a free user's AI cost at ≈ $0.15/month.

## Results (15% store commission)

| Users | Conv. | Payers | MRR (gross) | Store fees | RevenueCat | AI cost | Infra | Monthly profit | Margin |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 100 | 1% | 1 | $4.93 | $0.74 | $0.00 | $2.84 | $50.00 | -$48.65 | -987% |
| 100 | 3% | 3 | $14.78 | $2.22 | $0.00 | $3.41 | $50.00 | -$40.85 | -276% |
| 100 | 5% | 5 | $24.63 | $3.70 | $0.00 | $3.99 | $50.00 | -$33.05 | -134% |
| 100 | 10% | 10 | $49.27 | $7.39 | $0.00 | $5.42 | $50.00 | -$13.54 | -27% |
| 1,000 | 1% | 10 | $49.27 | $7.39 | $0.00 | $28.41 | $50.00 | -$36.54 | -74% |
| 1,000 | 3% | 30 | $148 | $22.17 | $0.00 | $34.14 | $50.00 | $41.50 | 28% |
| 1,000 | 5% | 50 | $246 | $36.95 | $0.00 | $39.87 | $50.00 | $120 | 49% |
| 1,000 | 10% | 100 | $493 | $73.90 | $0.00 | $54.20 | $50.00 | $315 | 64% |
| 10,000 | 1% | 100 | $493 | $73.90 | $0.00 | $284 | $100 | $34.65 | 7% |
| 10,000 | 3% | 300 | $1,478 | $222 | $0.00 | $341 | $100 | $815 | 55% |
| 10,000 | 5% | 500 | $2,464 | $370 | $0.00 | $399 | $100 | $1,595 | 65% |
| 10,000 | 10% | 1,000 | $4,927 | $739 | $24.27 | $542 | $100 | $3,522 | 71% |
| 50,000 | 1% | 500 | $2,464 | $370 | $0.00 | $1,421 | $325 | $348 | 14% |
| 50,000 | 3% | 1,500 | $7,390 | $1,109 | $48.90 | $1,707 | $325 | $4,201 | 57% |
| 50,000 | 5% | 2,500 | $12,317 | $1,848 | $98.17 | $1,994 | $325 | $8,053 | 65% |
| 50,000 | 10% | 5,000 | $24,635 | $3,695 | $221 | $2,710 | $325 | $17,684 | 72% |
| 100,000 | 1% | 1,000 | $4,927 | $739 | $24.27 | $2,841 | $675 | $647 | 13% |
| 100,000 | 3% | 3,000 | $14,781 | $2,217 | $123 | $3,414 | $675 | $8,352 | 57% |
| 100,000 | 5% | 5,000 | $24,635 | $3,695 | $221 | $3,987 | $675 | $16,056 | 65% |
| 100,000 | 10% | 10,000 | $49,270 | $7,390 | $468 | $5,420 | $675 | $35,317 | 72% |

## Sensitivity: 30% store commission

| Users | Conv. | MRR | Monthly profit (15%) | Monthly profit (30%) |
|---:|---:|---:|---:|---:|
| 10,000 | 3% | $1,478 | $815 | $593 |
| 10,000 | 5% | $2,464 | $1,595 | $1,226 |
| 50,000 | 3% | $7,390 | $4,201 | $3,092 |
| 50,000 | 5% | $12,317 | $8,053 | $6,205 |
| 100,000 | 3% | $14,781 | $8,352 | $6,135 |
| 100,000 | 5% | $24,635 | $16,056 | $12,361 |

## Break-even and targets

| Conversion | Break-even MAU (15%) | Break-even MAU (30%) | MAU for $5k MRR | MAU for $10k MRR |
|---:|---:|---:|---:|---:|
| 1% | 7,777 | 274,261 | 101,482 | 202,964 |
| 3% | 577 | 739 | 33,828 | 67,655 |
| 5% | 301 | 387 | 20,297 | 40,593 |
| 10% | 139 | 180 | 10,149 | 20,297 |

Break-even covers only the costs modelled above (no salaries or marketing).

## Takeaways

1. AI cost per Free user is small but not zero; at 1% conversion it is the main cost driver. Keep the Free quota server-side and adjustable (it is, in the `plans` table).
2. Conversion rate matters far more than user count for margin. Measure trial → paid early.
3. Store commission is the largest single cost for paying users; qualify for the 15% programs.
4. Reaching $5k MRR needs roughly 20,297 MAU at 5% conversion or 33,828 at 3%: plan acquisition accordingly.
5. Re-run with real provider invoices once usage data exists (`usage_records.cost_usd`).
