# Findings and recommendations

**Summary.** Average daily revenue fell 5.3% between Nov 4–10 and Nov 22–28, while traffic did not grow. The fall comes from fewer visitors, a shift of smartphone purchases from Apple to cheaper brands (prices of the same models unchanged), and fewer purchases in one category without `category_code`. Smartphones hold more than half of the potential value of abandoned carts, so they are the first place to test an intervention.

**Periods.** Traffic and price comparisons use Nov 4–10 vs Nov 22–28 (average per day). The funnel uses two windows, Nov 8–13 and Nov 18–30, because cart tracking changed on Nov 8 and Nov 14–17 is excluded as a data-collection anomaly.

## 1. What happened
Average daily revenue fell 5.3% between Nov 4–10 and Nov 22–28, although traffic did not grow: users −7.6%, sessions −4.8%, purchases −3.4%.

## 2. Why: three reasons
1. Traffic: The audience in the period November 22–28 fell by 7.6% compared to the period November 4–10, and the number of sessions also fell by 4.8%.
2. Purchase mix: Apple's share of smartphone purchases fell from ≈34% to ≈30%, while Samsung rose from ≈43% to ≈45% and Xiaomi from ≈11% to ≈13%. Prices of the same models did not change (+0.1%), so the average smartphone purchase got cheaper because the mix moved toward cheaper brands. The data do not show whether these are the same buyers switching.
3. Number of purchases: The drop in the number of purchases by 3.4% is fully explained by one category without `category_code` (−38% of purchases); the other categories together grew slightly.

## 3. Where the money is

Smartphones have the highest cart → purchase conversion (54–56%), ahead of the rest of the carts by about 14–15 pp, and at the same time form 54–55% of the total value of abandoned carts. Smartphones are about 35% of carts but 54–55% of the potential value of abandoned carts, because an abandoned smartphone cart is worth ≈450–465 against ≈165–190 elsewhere. In contrast, one category without `category_code` (2053013553559896355) and the cheapest price quartile (Q1) have consistently low conversion (32–34%), but the category accounts for only 3–4% of the potential value of abandoned carts, and Q1 for less than 1%. This shows that the lowest conversion does not necessarily mean the largest financial losses: it is important to consider not only the share of carts without a purchase but also their total value. The value of abandoned carts is the sum of the prices of the products in them, i.e. an upper bound of potential revenue, not lost revenue.

## 4. Recommendations

| Action | Segment | Expected effect | How to verify |
|---|---|---|---|
| Abandoned-cart reminder for smartphones | Smartphones | Upper bound: +1 pp of cart → purchase conversion ≈ +1.0% of revenue (Nov 8–13) and ≈ +0.9% (Nov 18–30); +2 pp ≈ +2.0% and ≈ +1.8%. Assumes the extra buyers resemble the average abandoned cart. | A/B test on a subset of users; metric: purchase within 24 h of the first cart. |
| Check price competitiveness and iPhone availability, launch targeted promotions on the most popular Apple models if needed | Apple | Returning the share from ≈30% to ≈34% is ≈ +3 thousand Apple purchases per week and ≈ +2 million currency units (≈4% of Nov 22–28 revenue), a rough upper bound. Assumption: those who switched to Samsung and Xiaomi would have bought Apple, and the total number of smartphone purchases does not change. The real effect is smaller. | Promotion on a subset of models or users with a control group. Metric: Apple's share of smartphone purchases and revenue per session. The data do not reveal the reason for the share decline (price, availability, competitors). |
| Obtain marketing data (channels, spend) and find out why the audience decreased | Traffic | Not evaluated: the data has no traffic sources | Compare visitor dynamics by channel and spend on them for November |
| Category audit: product group, catalog, prices vs. market | Category 2053013553559896355 (without category_code) | Even +5 pp of conversion gives less than 0.25% of revenue, but the category explains the whole drop in the number of purchases (−38% in this category) | First an analysis of the category's composition and prices, then an A/B test of changes with the metric "purchase within 24 hours after cart" |

Priority by confidence of the estimate: 1) reminder for smartphones (clear effect estimate, straightforward to test), 2) Apple (potentially larger effect, but the estimate is speculative), 3) traffic and the uncoded category (additional data needed first).

## 5. What the data do not say
- Why carts are abandoned: there are no payment or interface events.
- Why the audience decreased: there are no traffic sources, so channel effectiveness cannot be evaluated.
- Whether a +1–2 pp lift in conversion is achievable: this needs an experiment.
- Seasonality and trends: the data cover one month, so effects can be tied to specific weeks or to this month.
- Cart tracking changed on Nov 8 and Nov 14–17 is excluded as a data-collection anomaly; the cause of both is unknown, and the funnel covers only Nov 8–13 and Nov 18–30.
- The share of abandoned carts (≈50%) is an upper bound of losses: user–product pairs do not see product replacement in the cart.
- Conclusions about Apple and smartphones are hypotheses that require an experiment.
- Differences in conversion between segments show where carts are abandoned, not why.
