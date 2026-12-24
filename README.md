# MENA Health: Diabetes, Obesity & Health Spending

A Power BI dashboard that compares diabetes and obesity prevalence with health spending across 20 Middle East and North Africa (MENA) countries, and flags the countries with high need and low spending.

![Overview](images/overview.png)

## Business question

Which MENA countries have above-average diabetes prevalence but below-average health spending per person, and where should prevention and screening programs look first?

## Key findings

1. **Five of 20 countries are high need, low spend:** Syria, Algeria, Jordan, Egypt and Oman. Each has more diabetes than the MENA average (16.4%) and spends less per person than the average ($1,476).
2. **Syria and Algeria are the most severe gaps (Tier 1).** Both spend less than half the average, and Syria spends only about $122 per person. They also had the biggest rises in diabetes since 2011 (Algeria +10.5 points, Syria +9.1).
3. **Obesity has the strongest link with diabetes (r = 0.85).** Higher health spending did not go with lower diabetes: the correlation between spend and diabetes is +0.46, because wealthy Gulf countries also have high rates. This shows a link, not a cause.
4. Average adult obesity across the 20 countries rose from about 10% in 1980 to about 30% in 2024.

## Dashboard pages

| Page | What it shows |
|---|---|
| Overview | KPI cards, priority matrix, obesity vs diabetes scatter (bubble size = health spend), diabetes ranking by country |
| Recommendations | Findings, next steps, limitations |
| Trends | Obesity trend 1980 to 2024 (yearly and 5-year rolling average), change in diabetes prevalence 2011 to 2024 |

Supporting Excel analysis: regional averages and correlations are in the `summary` sheet of `raw-data/mena-health.xlsx`.

## Method

- **Data:** `raw-data/mena-health.xlsx` with four tables: Countries, Diabetes, Obesity, Spending.
- **Sources** (all downloaded from [Our World in Data](https://ourworldindata.org); download date: 17 December 2026):
  - [Diabetes prevalence](https://ourworldindata.org/grapher/diabetes-prevalence): share of people aged 20 to 79 with type 1 or type 2 diabetes, age-adjusted. Original source: International Diabetes Federation (Diabetes Atlas), via the World Bank.
  - [Adult obesity](https://ourworldindata.org/grapher/obesity-prevalence-adults-who-gho): share of adults aged 18+ with a BMI of 30 or more. Original source: World Health Organization, Global Health Observatory.
  - [Health expenditure per capita](https://ourworldindata.org/grapher/annual-healthcare-expenditure-per-capita): public plus private spending per person. Original source: WHO Global Health Expenditure Database, via the World Bank.
- **Periods:** diabetes and obesity are 2024; health spend is 2023 per capita, in current international $ (PPP).
- **Cleaning (Power Query):** renamed "Other" to "Other MENA" and "United Arab Emirates" to "UAE", set data types, and added a data-quality flag.
- **Averages are unweighted.** Each country counts equally, regardless of population.
- **Priority tiers** (calculated column in DAX):
  - Tier 1, severe gap: diabetes above the average and spend below 50% of the average spend.
  - Tier 2, moderate or borderline: diabetes above the average and spend below the average.
  - Monitor: everything else.
  The 50% cut-off is a judgment call. Algeria sits close to it ($732 against a threshold of about $738).
- **Data flag:** Syria, Yemen, Libya, Palestine, Lebanon and Iraq are marked "Verify" because they are on the World Bank FY26 [fragile and conflict-affected list](https://thedocs.worldbank.org/en/doc/5c7e4e268baaafa6ef38d924be9279be-0090082025/original/FCSListFY26.pdf), so their figures may be less reliable.

## Power BI measures (DAX)

The main measures are below. The full list is in `power bi/measures.dax`.

```
Avg Diabetes = DIVIDE(CALCULATE(AVERAGE(Diabetes[Diabetes_pct]), Diabetes[Year] = 2024), 100)

Avg Obesity 2024 = DIVIDE(CALCULATE(AVERAGE(Obesity[Obesity_pct]), Obesity[Year] = 2024), 100)

Avg Health Spend 2023 (int-$) = CALCULATE(AVERAGE(Spending[Health_Spend]), Spending[Year] = 2023)

Gap vs Avg Spend =
[Avg Health Spend 2023 (int-$)] - CALCULATE([Avg Health Spend 2023 (int-$)], ALL(Countries))

Priority Tier =
VAR AvgD = AVERAGE(Countries[Diabetes_pct])
VAR AvgS = AVERAGE(Countries[Health_Spend])
RETURN
SWITCH(
    TRUE(),
    Countries[Diabetes_pct] > AvgD && Countries[Health_Spend] < AvgS * 0.5, "Tier 1: Severe gap",
    Countries[Diabetes_pct] > AvgD && Countries[Health_Spend] < AvgS, "Tier 2: Moderate/Borderline",
    "Monitor"
)

Obesity 5Y Rolling Avg =
VAR y = MAX(Obesity[Year])
RETURN
CALCULATE(
    AVERAGE(Obesity[Obesity_pct]),
    FILTER(ALL(Obesity[Year]), Obesity[Year] > y - 5 && Obesity[Year] <= y)
)
```

## SQL analysis

Written for SQLite and tested in DB Browser for SQLite.

`sql/queries.sql` has 11 queries on `mena_health_clean` (one row per country) and `obesity_clean` (annual obesity, 1980 to 2024):

| Query | Question | Technique |
|---|---|---|
| Q1 | Top 5 countries by diabetes | `ORDER BY`, `LIMIT` |
| Q2 | Average diabetes per region | `GROUP BY` |
| Q3 | Each country vs its region average | window `AVG() OVER (PARTITION BY)` |
| Q4 | Rank in MENA and within region | `RANK()` |
| Q5 | Obesity change year over year | `LAG()` |
| Q6 | Year-over-year change for 2024 only | CTE + `LAG()` |
| Q7 | Country with the highest obesity each year | CTE + `ROW_NUMBER()` |
| Q8 | Do spending groups matter? | `CASE WHEN` |
| Q9 | High need, low spending countries | subqueries (returns the same 5 countries as the dashboard) |
| Q10 | Data quality check | `COUNT`, `NULL` checks |
| Q11 | Priority tiers, same rule as the dashboard | subqueries + CASE WHEN |

## Limitations

- Correlation is not causation. The correlations are at country level and do not describe individuals.
- Figures for countries on the World Bank FY26 fragile and conflict-affected list (Syria, Yemen, Libya, Palestine, Lebanon, Iraq) may be less reliable.
- Averages are unweighted.
- Diabetes figures are modelled estimates, not measured in every country, and they do not measure need on their own.
- Diabetes covers ages 20 to 79 and obesity covers ages 18+, so the two are not directly comparable.
- Some changes since 2011 look unusual (Lebanon -7.3, Yemen -4.1, Iran -2.1) and should be verified against the source.
- For 1980 to 1983 the 5-year rolling average uses fewer than 5 years of data.

## Recommendation

Start prevention and early screening work in Syria and Algeria. Verify Syria's spending figure before relying on it. Treat Oman as borderline and keep monitoring it. Before any decision, check how many cases are actually diagnosed in each country.

## Repository structure

```
mena-health-analysis/
├── README.md
├── raw-data/    mena-health.xlsx (data from Our World in Data)
├── sql/         queries.sql
├── power bi/    mena-health.pbix, mena-health-dashboard.pdf, measures.dax
└── images/      overview.png, recommendations.png, trends.png
```

To open the report, copy the `.pbix` and the Excel file to your computer, then in Power BI go to Transform data and change the file path in the Source step of each query to the location of `mena-health.xlsx`.

## Tools

Power BI (Power Query, DAX), SQL (SQLite), Excel.

## About

Built by Mariana Tawdrous, a pharmacist and medical nutrition advisor with 15+ years in healthcare, moving into healthcare and BI analytics in the UAE.
