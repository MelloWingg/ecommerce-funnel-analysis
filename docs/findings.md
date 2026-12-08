# Findings and recommendations

## 1. What happened
Revenue fell by 5.3%, although traffic did not grow. Users −7.6%, sessions −4.8%, purchases −3.4%, revenue −5.3%. The comparison was made for the periods November 4–10 and 22–28.

## 2. Why: three reasons
1. Traffic: The audience in the period November 22–28 fell by 7.6% compared to the period November 4–10, and the number of sessions also fell by 4.8%.
2. Compared to the first period, Apple's share of smartphone purchases dropped from ≈34% to ≈30%, and users migrated to cheaper brands: Samsung's share grew from ≈43% to ≈45%, Xiaomi's — from ≈11% to ≈13%. Prices of the same models did not change (+0.1%); what happened was precisely a migration to cheaper brands.
3. Number of purchases: The drop in the number of purchases by 3.4% is fully explained by one category without category_code (−38% of purchases); the other categories together grew slightly.

## 3. Where the money is
Smartphones have the highest cart → purchase conversion (54–56%), ahead of the rest of the carts by about 14–15 pp, and at the same time form 54–55% of the total value of abandoned carts. In contrast, one category without category_code (2053013553559896355) and the cheapest price quartile (Q1) have consistently low conversion (32–34%), but the category accounts for only 3–4% of the potential value of abandoned carts, and Q1 for less than 1%. This shows that the lowest conversion does not necessarily mean the largest financial losses: it is important to consider not only the share of carts without a purchase but also their total value. The value of abandoned carts is the sum of the prices of the products in them, i.e. an upper estimate of potential revenue, not lost revenue

## 4. Recommendations
| Action | Segment | Expected effect | How to verify |
|---|---|---|---|
| abandoned-cart reminder for smartphones | smartphones | an expected +1 pp of conversion gives ≈1.0% of revenue (w1) and ≈0.9% (w2), +2 pp ≈2% and ≈1.8% | verification by A/B test on a subset of users, metric: purchase within 24 hours after cart |
| Check price competitiveness and iPhone availability, launch targeted promotions on the most popular Apple models if needed | Apple | Upper estimate: returning the share from ≈30% to ≈34% is ≈ +3 thousand Apple purchases per week and ≈ +2 million revenue (≈4% of week 22-28 revenue). Assumption: those who switched to Samsung and Xiaomi would have bought Apple, and the total number of smartphone purchases does not change. The real effect is smaller. | Promotion on a subset of models or users with a control group. Metric: Apple's share of smartphone purchases and revenue per session. The data do not reveal the reason for the share decline (price, availability, competitors). |
| Obtain marketing data (channels, spend) and find out why the audience decreased | Traffic | Not evaluated: the data has no traffic sources | Compare visitor dynamics by channel and spend on them for November |
| Category audit: product group, catalog, prices vs. market | Category 2053013553559896355 (without category_code) | Even +5 pp of conversion gives less than 0.25% of revenue, but the category explains the drop in purchases (−38%) | First an analysis of the category's composition and prices, then an A/B test of changes with the metric "purchase within 24 hours after cart" |

Priority by confidence of the estimate: 1) reminder for smartphones (clear effect estimate, cheap to implement), 2) Apple (potentially larger effect, but the estimate is speculative), 3) traffic and the cheap category (additional data needed first).

## 5. What the data do not say
The exact reasons for churn cannot be determined due to the absence of a payment event.
Without traffic sources, it is impossible to evaluate the effectiveness of different channels and explain why the audience decreased
The data covers only one month, which imposes its own limitations on the analysis and makes the analytics more sensitive to seasonality within weeks and the specific month.
November 14–17 is excluded as a data-collection anomaly, and carts before November 8 were recorded incompletely, so the funnel is analyzed only for later days.
The data do not show the reachability of +1–2 pp.
Conclusions about Apple and smartphones are hypotheses that require an experiment.
The share of abandoned carts (≈50%) is an upper estimate of losses, because analysis by user-product pairs does not see product replacement in the cart.
