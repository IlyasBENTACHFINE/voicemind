#!/usr/bin/env python3
"""VoiceMind unit-economics simulation.

Every number below is an ASSUMPTION unless stated otherwise. Prices are
hypotheses (not validated with users); provider prices change and must be
re-checked before any decision. This is a planning model, not a forecast.

Usage: python3 scripts/financial_simulation.py  → writes docs/product/financial-simulation.md
"""
from dataclasses import dataclass
import pathlib

# ---------------------------------------------------------------- assumptions
A = {
    # Pricing hypotheses (USD, before store commission; VAT ignored, see notes)
    "price_monthly": 5.99,
    "price_annual": 39.99,
    "share_annual": 0.40,            # 40% of payers choose annual
    # Store commission: 15% (Apple Small Business Program / Google subscriptions).
    # 30% shown as a sensitivity row.
    "store_fee": 0.15,
    # AI provider prices (configurable in Edge Function env; verify current list prices)
    "stt_per_min": 0.006,
    "llm_in_per_mtok": 0.50,
    "llm_out_per_mtok": 2.00,
    "tokens_in_per_extraction": 1500,  # system prompt + date table + transcript
    "tokens_out_per_extraction": 350,
    # Behaviour of MONTHLY ACTIVE users
    "free_recordings": 5, "free_avg_seconds": 25, "free_text_extractions": 4,
    "pro_recordings": 45, "pro_avg_seconds": 50, "pro_text_extractions": 15,
    # Infrastructure (monthly, by MAU tier) — Supabase plan + compute add-ons, rough
    "infra_tiers": [(1_000, 25), (10_000, 75), (50_000, 300), (100_000, 650), (10**9, 1500)],
    "fixed_other": 25,                # domain, email, Apple $99/yr amortized, misc
    # RevenueCat: free below $2,500 monthly tracked revenue, then ~1% (verify)
    "rc_free_mtr": 2500, "rc_rate": 0.01,
}

USERS = [100, 1_000, 10_000, 50_000, 100_000]
CONVERSIONS = [0.01, 0.03, 0.05, 0.10]


def extraction_cost():
    return (A["tokens_in_per_extraction"] * A["llm_in_per_mtok"] + A["tokens_out_per_extraction"] * A["llm_out_per_mtok"]) / 1e6


def ai_cost_per_user(pro: bool):
    rec = A["pro_recordings"] if pro else A["free_recordings"]
    secs = A["pro_avg_seconds"] if pro else A["free_avg_seconds"]
    text = A["pro_text_extractions"] if pro else A["free_text_extractions"]
    stt = rec * secs / 60 * A["stt_per_min"]
    llm = (rec + text) * extraction_cost()  # every recording is also extracted
    return stt + llm


def infra(users):
    for cap, cost in A["infra_tiers"]:
        if users <= cap:
            return cost + A["fixed_other"]


def arpu_gross():
    """Average recognized monthly revenue per payer (annual spread over 12 months)."""
    return (1 - A["share_annual"]) * A["price_monthly"] + A["share_annual"] * A["price_annual"] / 12


@dataclass
class Row:
    users: int
    conv: float
    payers: int
    mrr: float
    fees: float
    rc: float
    net_rev: float
    ai: float
    infra: float
    profit: float

    @property
    def margin(self):
        return self.profit / self.mrr if self.mrr else float("nan")


def simulate(users, conv, fee=None):
    fee = A["store_fee"] if fee is None else fee
    payers = round(users * conv)
    mrr = payers * arpu_gross()
    fees = mrr * fee
    rc = max(0.0, mrr - A["rc_free_mtr"]) * A["rc_rate"] if mrr > A["rc_free_mtr"] else 0.0
    ai = payers * ai_cost_per_user(True) + (users - payers) * ai_cost_per_user(False)
    inf = infra(users)
    net = mrr - fees - rc
    return Row(users, conv, payers, mrr, fees, rc, net, ai, inf, net - ai - inf)


def breakeven_users(conv, fee=None):
    n = 10
    while n < 10**7:
        if simulate(n, conv, fee).profit >= 0:
            return n
        n = int(n * 1.05) + 1
    return None


def users_for_mrr(target, conv):
    return int(target / (arpu_gross() * conv)) + 1


def money(x):
    sign = "-" if x < 0 else ""
    x = abs(x)
    return f"{sign}${x:,.0f}" if x >= 100 else f"{sign}${x:,.2f}"


def main():
    out = []
    w = out.append
    w("# VoiceMind — Financial Simulation\n")
    w("> **Planning model, not a forecast.** All inputs are assumptions. Prices are hypotheses that have not been "
      "validated with users; AI and infrastructure prices change and must be re-verified. The $5k–$10k MRR figure is "
      "a business target, never a guaranteed outcome. Regenerate with `python3 scripts/financial_simulation.py`.\n")
    w("## Assumptions\n")
    w("| Input | Value |\n|---|---|")
    w(f"| Monthly / annual price (hypothesis) | ${A['price_monthly']} / ${A['price_annual']} |")
    w(f"| Payers choosing annual | {A['share_annual']:.0%} |")
    w(f"| Recognized monthly revenue per payer (annual ÷ 12) | {money(arpu_gross())} |")
    w(f"| Store commission (base / sensitivity) | {A['store_fee']:.0%} / 30% |")
    w(f"| Speech-to-text | ${A['stt_per_min']}/audio minute |")
    w(f"| LLM | ${A['llm_in_per_mtok']}/M input, ${A['llm_out_per_mtok']}/M output tokens; "
      f"{A['tokens_in_per_extraction']} in + {A['tokens_out_per_extraction']} out per extraction ≈ {money(extraction_cost())} |")
    w(f"| Free MAU usage | {A['free_recordings']} recordings × {A['free_avg_seconds']} s + {A['free_text_extractions']} text → "
      f"AI ≈ {money(ai_cost_per_user(False))}/month |")
    w(f"| Pro usage | {A['pro_recordings']} recordings × {A['pro_avg_seconds']} s + {A['pro_text_extractions']} text → "
      f"AI ≈ {money(ai_cost_per_user(True))}/month |")
    w(f"| Infrastructure | tiered by MAU: " + ", ".join(f"≤{c:,}: ${v}" for c, v in A['infra_tiers'][:-1]) +
      f"; + ${A['fixed_other']} fixed |")
    w(f"| RevenueCat | free below ${A['rc_free_mtr']:,} MTR, then {A['rc_rate']:.0%} (verify current terms) |")
    w("| Not modelled | VAT/sales tax (stores remit it; prices may be tax-inclusive), refunds, churn, trials, "
      "marketing spend, salaries, income tax, currency effects, regional price tiers |\n")
    w("\"Users\" means monthly active users. Worst case for cost: the Free plan's hard caps (10 recordings × 60 s) "
      "bound a free user's AI cost at ≈ " +
      money(10 * 60 / 60 * A['stt_per_min'] + (10 + 50) * extraction_cost()) + "/month.\n")

    w("## Results (15% store commission)\n")
    w("| Users | Conv. | Payers | MRR (gross) | Store fees | RevenueCat | AI cost | Infra | Monthly profit | Margin |")
    w("|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for u in USERS:
        for c in CONVERSIONS:
            r = simulate(u, c)
            w(f"| {u:,} | {c:.0%} | {r.payers:,} | {money(r.mrr)} | {money(r.fees)} | {money(r.rc)} | {money(r.ai)} | "
              f"{money(r.infra)} | {money(r.profit)} | {r.margin:.0%} |" if r.mrr else
              f"| {u:,} | {c:.0%} | 0 | $0 | $0 | $0 | {money(r.ai)} | {money(r.infra)} | {money(r.profit)} | — |")

    w("\n## Sensitivity: 30% store commission\n")
    w("| Users | Conv. | MRR | Monthly profit (15%) | Monthly profit (30%) |")
    w("|---:|---:|---:|---:|---:|")
    for u in [10_000, 50_000, 100_000]:
        for c in [0.03, 0.05]:
            a, b = simulate(u, c), simulate(u, c, 0.30)
            w(f"| {u:,} | {c:.0%} | {money(a.mrr)} | {money(a.profit)} | {money(b.profit)} |")

    w("\n## Break-even and targets\n")
    w("| Conversion | Break-even MAU (15%) | Break-even MAU (30%) | MAU for $5k MRR | MAU for $10k MRR |")
    w("|---:|---:|---:|---:|---:|")
    for c in CONVERSIONS:
        w(f"| {c:.0%} | {breakeven_users(c):,} | {breakeven_users(c, 0.30):,} | {users_for_mrr(5000, c):,} | {users_for_mrr(10000, c):,} |")
    w("\nBreak-even covers only the costs modelled above (no salaries or marketing).\n")

    w("## Takeaways\n")
    w("1. AI cost per Free user is small but not zero; at 1% conversion it is the main cost driver. Keep the Free "
      "quota server-side and adjustable (it is, in the `plans` table).")
    w("2. Conversion rate matters far more than user count for margin. Measure trial → paid early.")
    w("3. Store commission is the largest single cost for paying users; qualify for the 15% programs.")
    w("4. Reaching $5k MRR needs roughly " + f"{users_for_mrr(5000, 0.05):,}" + " MAU at 5% conversion or " +
      f"{users_for_mrr(5000, 0.03):,}" + " at 3%: plan acquisition accordingly.")
    w("5. Re-run with real provider invoices once usage data exists (`usage_records.cost_usd`).")
    path = pathlib.Path(__file__).resolve().parent.parent / "docs/product/financial-simulation.md"
    path.write_text("\n".join(out) + "\n")
    print(f"wrote {path}")
    # quick self-checks
    r = simulate(1000, 0.05)
    assert r.payers == 50 and abs(r.mrr - 50 * arpu_gross()) < 1e-9
    assert simulate(100, 0.01).payers == 1


if __name__ == "__main__":
    main()
