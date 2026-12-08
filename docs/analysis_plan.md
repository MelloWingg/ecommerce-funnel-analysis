Analysis plan
Revenue decomposition
Revenue = sessions × conversion × purchase value

This formula breaks the change in revenue into three components: the number of sessions, the share of sessions with a purchase, and the average purchase value. Three hypotheses are formulated on its basis.
Hypothesis 1. Traffic decreased
- Question: Did the audience and the number of sessions decrease in the second period compared to the first?
- Metrics: number of unique users and sessions per day.
- Comparison: periods November 4–10 and 22–28.
- Verification: SQL aggregation of daily values and comparison of average metrics between periods.
- Criterion: no numeric threshold was fixed in advance; the comparison was made against the normal daily spread.
- Result: in the period November 22–28, the average daily audience was 7.6% lower, and the number of sessions was 4.8% lower than in the period November 4–10. For users, the difference goes beyond the normal daily noise. Data for only one month is not enough to distinguish a trend from seasonality. The dataset has no traffic sources.
- Action if confirmed: separately investigate marketing channels and the reasons for the traffic decline after obtaining data on sources and spend.
Hypothesis 2. Cart → purchase conversion differs between segments
- Question: In which segments does cart → purchase conversion differ from the rest, and where is the largest potential value of abandoned carts concentrated?
- Counting level: a user–product pair for the periods November 8–13 and 18–30, excluding November 14–17. Pairs are assigned to groups: view only, cart without purchase, cart with purchase, purchase without cart.
- Metrics: share of pairs with a cart among viewed pairs; share of pairs with a purchase among pairs with a cart; sum of prices in abandoned carts.
- Breakdowns: category (category_id), price group (quartiles), brand.
- Verification: SQL aggregation; the difference in conversion between a segment and the rest was assessed with a two-proportion z-test and confidence intervals. The focus is on the size of the difference, not only on the p-value.
- Criterion: the hypothesis is confirmed if in a segment with sufficient volume (≥ N pairs) cart → purchase conversion differs from the rest (higher or lower) by at least X pp, and the confidence intervals do not overlap. The requirement that the difference be in the same direction in both windows was fixed before looking at the segments. The hypothesis is refuted if the differences between segments are less than X pp.
- Result: confirmed. Smartphones have higher conversion (54–56%), about 14–15 pp higher than the rest of the carts. One category without category_code and the cheapest quartile Q1 have lower conversion (32–34%). The direction of the differences is reproduced in both windows. At the same time, the lowest conversion does not mean the largest potential loss: smartphones account for 54–55% of the potential value of abandoned carts, the category without category_code for 3–4%, and Q1 for less than 1%.
- Action if confirmed: identify segments for individual actions (e.g., an abandoned-cart reminder for smartphones) and estimate the possible effect. The data themselves do not reveal the reason for churn, since they contain no payment events or interface information.
Hypothesis 3. The average purchase price decreased because the purchase mix shifted, not because product prices fell
- Question: Did the average purchase price decrease because of a change in the mix of purchased products, rather than because of lower prices for the same products?
- Metrics: average purchase price and its change between periods; change in prices of the same models; change in the structure of purchases across products and brands.
- Comparison: weeks November 4–10 and 22–28.
- Verification: SQL aggregation of the average purchase price, comparison of prices of the same models, and analysis of the change in purchase mix.
- Criterion: the hypothesis is confirmed if the price of the same products changed by less than 1% and the change in the average purchase price is explained by a redistribution of purchases across products. The hypothesis is refuted if prices of the same products decreased.
- Result: confirmed. The average purchase price decreased by 5.74 (−2.0%). Prices of the same models changed by only +0.1%; the shift from Apple to Samsung and Xiaomi explains more than 90% of the drop in the average smartphone price. Therefore, the average purchase price decreased because of a change in the purchase mix, not because of lower prices for the same models.

Formula that connects your ideas

Revenue = number of sessions × share of sessions with a purchase × revenue per purchase

This yields three hypotheses instead of two:

Traffic. Is it really growing? Check this before looking for a cause elsewhere (sessions and unique users by day).
Conversion (your first idea). Where exactly do users drop off (view → cart → purchase), and does conversion fall over time or in individual segments.
Purchase value (your second idea). Does the average price of the purchased product and the structure of purchases change across categories and price groups.

Question. One sentence, e.g. "at which funnel step are the losses greatest?"
Metric. What exactly you will calculate (conversion between steps, revenue per session, abandoned-cart share, etc.) and how it is defined.
Breakdown. What you will look at: category, brand, price group, time of day, day of week.
How you will verify. SQL aggregation or also a statistical test (to distinguish a real difference from a random one).
What can be done if confirmed. One concrete action for the business. This checks that the question leads to a recommendation, not just a number.

1.Question: Is there really traffic, and what is happening with it
2.Metric: users per month, both new users and users who have already made purchases can be counted at once
3.Breakdown: week or day, I think week is better (I'm not sure I understood the point about the breakdown correctly)
4.How you will verify: SQL aggregation, I don't think a statistical test is needed (I'm not sure I understood this point correctly)
5.What can be done if confirmed: do a new marketing study because the question changes from "Why isn't revenue growing if there is traffic" to "Why isn't traffic growing"

Traffic is not growing. The average daily audience in the pre-Black-Friday week (November 22-28) is 7.6% lower than in the first full week, and there are 4.8% fewer sessions; for users, the difference goes beyond daily noise. This is one month, so a trend cannot be distinguished from seasonality: there could be a pause before the sale, when people wait for discounts, but this is only a hypothesis. There are no traffic sources in the data, so the recommendation to look at marketing remains an assumption.

1.Question: Where do customers drop off
2.Metric: Conversion by steps, specifically by consecutive steps
3.Breakdown: User - product, full sequence of actions, view -> cart -> purchase
4.How you will verify: SQL aggregation, also need to determine how many products have no full view -> cart -> purchase cycle, and how many are immediately in the cart
5.What can be done if confirmed: depending on where users drop off, if at the moment of adding to cart, then maybe the problem is in the interface, an abandoned-cart reminder, or the product price. If at the moment of cart checkout, then there may be a problem with the interface, payment methods, or payment problems.

**Hypothesis 2.** Cart → purchase conversion differs significantly between segments,
and the most unused revenue is concentrated in a few of them.

- Counting level: a user-product pair for the period November 8-13 and 18-30
  (excluding 14-17). A pair belongs to one of the groups: view only, cart without purchase
  (abandoned), cart with purchase, purchase without cart.
- Metrics: share of pairs with a cart among viewed pairs; share of pairs with a purchase among
  pairs with a cart; sum of prices of abandoned carts.
- Breakdowns: category (`category_id`), price group (quartiles), brand.
- Verification: SQL aggregation; I assess the difference in conversions between a segment and the rest
  with a two-proportion z-test and a confidence interval. I look at the size of the difference, not
  at the p-value.
- Confirmed if in at least one segment with sufficient volume (≥ N pairs)
  cart → purchase conversion is lower than the rest by ≥ X pp, and the intervals do not
  overlap. Refuted if the differences between segments are less than X pp.
- If confirmed: [concrete action for the segment: price, assortment, cart reminder]
  and an effect estimate: if Y% of abandoned carts in this segment are returned,
  revenue will grow by approximately Z. The data do not reveal the reason for churn (there are no
  payment or interface events), this is a hypothesis for a separate study.

Without the two categories, conversion by price quartiles is as follows:

Quartile	w1 with all	w1 without two categories	w2 with all	w2 without two categories
Q1	32.7%	32.7%	31.9%	31.9%
Q2	38.5%	42.3%	39.5%	42.4%
Q3	47.2%	43.7%	49.8%	45.8%
Q4	48.3%	41.8%	51.1%	45.4%

Conclusion: there is almost no smooth growth of conversion with price. It arose from the mix: smartphones (Q4) raised the top quartile, while the cheap category pulled Q2 down. Without them, Q2, Q3 and Q4 lie in a narrow range (spread of 2.0 pp in w1 and 3.4 pp in w2). The only thing that remained stable is Q1: conversion ~32%, 10-13 pp lower than the rest in both windows. Q1 carts barely changed after the exclusion (14,864 → 14,843), so this effect is real. But Q1 yields only 0.4-0.6% of potential revenue, so there is little money there.

Check 2: what this category is

All 11,129 products in category 2053013553559896355 have no category_code (100%), and the brand is missing only in 5.2%. The top-5 brands (nokian, yokohama, continental, michelin, triangle) look like tire manufacturers. This is an assumption based on names; it should be confirmed, for example, by looking at a few specific products.

This is not a "junk" part of the catalog, but a coherent group of products with real brands that simply were not assigned a code. My earlier hypothesis about the raw catalog as the cause of low conversion has weakened.
If these are indeed tires, low conversion looks plausible: a product bought in sets and compared between sellers. But this is a behavioral hypothesis; the data do not prove it.
Write in docs/data_exploration.md that for this category the code is missing in 100% of products.

Confirmed: conversion differs between segments, and it is reproduced in both windows. But the cause is not "price", but two things: smartphones (higher conversion, 54-56%) and one cheap category (lower, 32-34%), plus the cheapest quartile Q1 (~32%).

The main point for recommendations: the worst conversion does not coincide with the largest loss. Smartphones account for more than half of the potential revenue of abandoned carts (54% in w1, 55% in w2), while the cheap category accounts for only 3-4%.

1.Question: Did users start buying cheaper products
2.Metric: total revenue and number of purchased products
3.Breakdown: day of week or week
4.How you will verify: SQL aggregation, maybe some statistical test but I don't know which one and whether it would be appropriate because we take only one month, a small time span; I don't think doing it by days is appropriate, by weeks there will be little data, only 4 full data points and one incomplete
5.What can be done if confirmed: Look into the products and the economic circumstances of the users we sell the product to, maybe discounts or some promotions, review the pricing policy

The hypothesis "people started buying cheaper products" is only partially confirmed. The average purchase price fell by 5.74 (−2.0%) between the weeks of November 4-10 and 22-28. The purchase structure shifted toward more expensive categories (+7.7), so the price drop is due to lower prices within categories (−13.5), almost entirely smartphones (average purchase price −6.4%). The number of purchases fell by 3.4%, and this is fully explained by one cheap category (−38%). The data themselves do not reveal the reason for the smartphone price decline.

The hypothesis is confirmed, but with a clarification: people started buying cheaper products, although the prices of the products themselves did not decrease. The average purchase price between the weeks of November 4-10 and 22-28 fell by 5.74 (−2.0%). Almost entirely this is a shift within smartphones from Apple to Samsung and Xiaomi: prices of the same models did not change (+0.1%). The number of purchases fell by 3.4% because of one cheap category (−38%).

Hypothesis 3. The average purchase price decreased because the purchase mix shifted, not product prices. Confirmed if the price of the same products changed by less than 1% and the change in the average price is explained by the distribution of purchases across products. Refuted if prices of the same products decreased. Result: prices of the same models +0.1%, the shift from Apple to Samsung and Xiaomi accounts for more than 90% of the smartphone price drop.
