# Analysis plan

## Revenue decomposition

Revenue = sessions × conversion × purchase value

For this data, Nov 4–10 vs Nov 22–28: sessions −4.8%, purchases per session +1.5%, average purchase price −2.0%, revenue −5.3%.

This formula breaks the change in revenue into three components: the number of sessions, the share of sessions with a purchase, and the average purchase value. Three hypotheses are formulated on its basis.

### Hypothesis 1. Traffic decreased

- Question: Did the audience and the number of sessions decrease in the second period compared to the first?
- Metrics: number of unique users and sessions per day.
- Comparison: periods November 4–10 and 22–28.
- Verification: SQL aggregation of daily values and comparison of average metrics between periods.
- Criterion: no numeric threshold was fixed in advance; the change was compared with the normal daily spread (coefficient of variation of daily values within each week).
- Result: confirmed for users, weaker for sessions. In Nov 22–28 the average daily audience was 7.6% lower and sessions 4.8% lower than in Nov 4–10. For users the difference exceeds the daily spread (3.7% and 2.3%); for sessions (6.5% and 3.3%) it is close to the noise level. One month is not enough to separate a trend from seasonality, and the dataset has no traffic sources.
- Action if confirmed: separately investigate marketing channels and the reasons for the traffic decline after obtaining data on sources and spend.

### Hypothesis 2. Cart → purchase conversion differs between segments

- Question: In which segments does cart → purchase conversion differ from the rest, and where is the largest potential value of abandoned carts concentrated?
- Counting level: a user–product pair for the periods November 8–13 and 18–30, excluding November 14–17. Pairs are assigned to groups: view only, cart without purchase, cart with purchase, purchase without cart.
- Metrics: cart → purchase conversion within 24 h of the first cart (only carts created at least 24 h before the end of the window); sum of average prices of abandoned carts (potential, not lost, revenue).
- Breakdowns: category (`category_id`) and price group (quartiles of the average product price).
- Verification: SQL aggregation; the difference between a segment and the rest of the same window with a 95% confidence interval of the difference between two proportions. The size of the difference matters more than significance, because with hundreds of thousands of carts almost any difference is significant.
- Criterion (thresholds fixed before looking at the segment results): X = 2.5 pp and N = 10,000 carts per segment in each window. Confirmed for a segment if its conversion differs from the rest of the same window by at least X in both windows, in the same direction, and the 95% interval of the difference excludes zero. Refuted if no segment with at least N carts meets this.
- Result: confirmed. Smartphones convert at 54–56%, 14–15 pp above the rest in both windows. One category without `category_code` (2053013553559896355) and the cheapest price quartile Q1 convert at about 32–34%, 12–16 pp below the rest. Quartiles Q2–Q4 also meet the criterion, but that gradient is mostly a mix effect: without smartphones and the uncoded category, Q2–Q4 lie within 2–3.4 pp of each other. The lowest conversion is not the largest loss: smartphones hold 54–55% of the potential value of abandoned carts, the uncoded category 3–4%, Q1 less than 1%.

Cart → purchase conversion within 24 h by price quartile, with and without the two categories (smartphones and the uncoded category).

| Quartile | Nov 8–13 with all | Nov 8–13 without two categories | Nov 18–30 with all | Nov 18–30 without two categories |
|---|---|---|---|---|
| Q1 | 32.7% | 32.7% | 31.9% | 31.9% |
| Q2 | 38.5% | 42.3% | 39.5% | 42.4% |
| Q3 | 47.2% | 43.7% | 49.8% | 45.8% |
| Q4 | 48.3% | 41.8% | 51.1% | 45.4% |

### Hypothesis 3. The average purchase price decreased because the purchase mix shifted, not because product prices fell

- Question: Did the average purchase price decrease because of a change in the mix of purchased products, rather than because of lower prices for the same products?
- Metrics: average purchase price and its change between periods; change in prices of the same models; change in the structure of purchases across products and brands.
- Comparison: weeks November 4–10 and 22–28.
- Verification: SQL aggregation of the average purchase price, comparison of prices of the same models, and analysis of the change in purchase mix.
- Criterion (formulated after seeing the results): confirmed if the price of the same products changed by less than 1% and the change in the average purchase price is explained by a redistribution of purchases rather than by price cuts. Refuted if prices of the same products decreased.
- Result: confirmed. The average purchase price fell by 5.74 (−2.0%). At category level the mix moved toward pricier categories (+7.73), so the net drop came from within-category changes (−13.47), almost entirely smartphones. Inside smartphones prices of models sold in both weeks changed by only +0.1%, while Apple's share of smartphone purchases fell from 34.4% to 30.2% and Samsung and Xiaomi grew. Most of the drop in the average smartphone price is therefore a brand-mix shift, not price cuts (a rough attribution, not a formal decomposition).
