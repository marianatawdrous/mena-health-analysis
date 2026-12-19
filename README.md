# Diabetes, Obesity and Health Spending in MENA

An end-to-end analysis of 20 Middle East and North Africa countries using Excel (Power Query), SQL (SQLite) and Power BI (DAX). All data is public.

![Excel summary](summary.png)

## Business question
Do MENA countries that spend more on health have less diabetes and obesity? Which countries have high need but low spending?

## Short answer
No. Across 20 countries, higher health spending goes with **more** diabetes (correlation 0.46), not less. The strongest link is between obesity and diabetes (0.85). Five countries combine above-average diabetes with below-average spending: Egypt, Jordan, Syria, Algeria and Oman.

## Data sources
Downloaded from Our World in Data (raw files are in `raw-data/`).

| Dataset | Original source | Years used | Unit |
|---|---|---|---|
| Diabetes prevalence | International Diabetes Federation, via World Bank | 2011 and 2024 | % of people aged 20-79 (age-standardized) |
| Adult obesity | WHO Global Health Observatory | 1980-2024 (2024 for the main analysis) | % of adults 18+ (crude estimate), BMI 30 or more |
| Health spending per person | WHO Global Health Expenditure Database, via World Bank | 2000-2023 (2023 for the main analysis) | Current international $ (PPP) |

**Scope:** Algeria, Bahrain, Djibouti, Egypt, Iran, Iraq, Israel, Jordan, Kuwait, Lebanon, Libya, Morocco, Oman, Palestine, Qatar, Saudi Arabia, Syria, Tunisia, UAE, Yemen.

**Regions I defined:** Gulf (Bahrain, Kuwait, Oman, Qatar, Saudi Arabia, UAE), Levant (Iraq, Israel, Jordan, Lebanon, Palestine, Syria), North Africa (Algeria, Egypt, Libya, Morocco, Tunisia), Other (Djibouti, Iran, Yemen).

## Project structure
```
raw-data/          3 source CSV files
mena-health.xlsx   Excel stage: Power Query, XLOOKUP, pivot, charts
sql/               queries.sql (10 queries) + mena_health.db (SQLite)
power bi/          mena-health.pbix, mena-health-dashboard.pdf, measures.dax
```

## 1. Data cleaning (Excel / Power Query)
1. **Checked each source and date range.** My first diabetes download was a different WHO dataset that stopped in 2014, so I replaced it with the IDF dataset (2000-2024).
2. **Checked for duplicates and empty values.** None found.
3. **Found impossible values.** Australia and Cameroon show 0% diabetes in 2000, most likely missing data recorded as zero. I excluded 2000. It does not affect the 20 MENA countries.
4. **Removed rows that are not countries** (World, income groups). They use codes starting with `OWID_`, but Kosovo also has one and is a real country, so I filtered with a MENA country list, not by code prefix.
5. **Joined on ISO country code, not country name**, because names differ between sources.
6. **Dropped an unneeded column** (OWID world region) and renamed columns clearly.
7. **Validated every join.** Each merge matched 20 of 20 countries, and a `Data_flag` column confirms no missing data.
8. **Built in Power Query**, so the steps are recorded and repeat on refresh.

## 2. Excel analysis
- One table of 20 countries with `XLOOKUP` (2011 diabetes and change to 2024), `CORREL`, `AVERAGEIFS` and `COUNTIFS`.
- Pivot table with a region slicer.
- Scatter chart of obesity vs diabetes with trendline and country labels.

## 3. SQL analysis (SQLite)
10 queries in `sql/queries.sql`, run on `sql/mena_health.db` (tables `mena_health_clean` with 20 rows and `obesity_clean` with 9,270 rows):

| # | Question | Technique |
|---|---|---|
| 1 | Top 5 countries by diabetes | ORDER BY, LIMIT |
| 2 | Average by region | GROUP BY |
| 3 | Each country vs its region average | window function (`OVER PARTITION BY`) |
| 4 | Rank overall and within region | RANK |
| 5 | Obesity change year over year | LAG |
| 6 | 2024 only | CTE |
| 7 | Top obesity country each year | ROW_NUMBER |
| 8 | Low / Medium / High spending groups | CASE WHEN |
| 9 | High need, low spend | subqueries |
| 10 | Data quality check | IS NULL sums |

## 4. Power BI dashboard
Star schema: a `Countries` table connected one-to-many to Diabetes, Obesity and Spending on country code. Three pages: **Overview** (cards, region slicer, map, ranking, scatter), **Recommendations** (high need, low spend table) and **Trends** (obesity over time with 5-year rolling average, share of countries by region). A custom theme keeps colours consistent.

Preview: `power bi/mena-health-dashboard.pdf`

**10 DAX measures** (`power bi/measures.dax`): Avg Diabetes 2024, Avg Obesity 2024, Avg Health Spend 2023, Diabetes Rank (`RANKX`), Obesity Change vs Prev Year (`VAR`), Obesity Yearly Avg, Obesity 5Y Rolling Avg, Country Count, % of Countries (`DIVIDE`, `ALL`), Priority Flag.

I checked the same numbers in four tools (pivot table, AVERAGEIFS, SQL, DAX) and they matched.

## Findings
1. **Obesity and diabetes are strongly linked** (correlation 0.85).
2. **More spending does not mean less diabetes.** Spending vs diabetes is +0.46, spending vs obesity +0.38. Qatar spends about $2,901 per person and has 24.6% diabetes. Morocco spends about $606 and has 11.9%.
3. **Spending groups (SQL):** the 6 high-spending countries average 21.0% diabetes and 35.3% obesity. The 10 low-spending countries average 14.4% and 27.7%.
4. **Regions (2024):** Gulf has the highest diabetes (22.2%) and obesity (36.4%) and the highest spending ($2,778 per person). "Other" (Djibouti, Iran, Yemen) is lowest on all three.
5. **Above and below the trend:** Algeria (+4.5), UAE (+4.3) and Kuwait (+2.9) have more diabetes than their obesity predicts. Iraq (-6.8), Iran (-4.9) and Lebanon (-4.8) have less. Under-diagnosis is one possible explanation, but I have not tested it.
6. **Largest rise since 2011:** Algeria (+10.5 points), Syria (+9.1) and Jordan (+8.4).
7. **Obesity trend:** the MENA average rose from 10.4% in 1980 to 30.2% in 2024. Kuwait had the highest obesity until 2021, and Egypt has been highest since 2022.
8. **High need, low spend:** Egypt, Jordan, Syria, Algeria and Oman have diabetes above the MENA average (16.4%) and spending below it ($1,476). They average 19.3% diabetes and $800 spending.

## Limitations
- **Only 20 countries.** Correlation shows a link, not a cause.
- **Different definitions.** Diabetes is age-standardized (20-79) and obesity is crude (18+), so they are not perfectly comparable.
- **Different years.** Diabetes and obesity are 2024, spending is 2023.
- **Diabetes has only two years (2011 and 2024)**, so its trend is limited.
- **Some falls look unreliable.** Diabetes falls in Lebanon (-7.3), Yemen (-4.1) and Iran (-2.1) while rising almost everywhere else. This may come from estimation methods, so treat it with caution.
- **Simple averages.** Region and MENA averages are not weighted by population.
- **Spending is total health spending**, not spending on diabetes or prevention.

## Next steps
- Add population weighting.
- Add undiagnosed-diabetes data to test the under-diagnosis idea.
- Compare spending on prevention with spending on treatment.

## Tools
Excel (Power Query, XLOOKUP, CORREL, pivot tables), SQLite (DB Browser), Power BI (DAX), GitHub.

*I used AI assistance for guidance, including writing some of the SQL queries. I ran and checked all results myself.*
