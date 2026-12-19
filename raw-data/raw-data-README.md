# Raw data

Original files, as downloaded from Our World in Data (ourworldindata.org). I did not edit them. All cleaning is done in Power Query (see the main README).

| File | Original source | Years | Unit | Rows |
|---|---|---|---|---|
| `diabetes.csv` | International Diabetes Federation, via World Bank | 2000-2024 | % of people aged 20-79 (age-standardized) | 455 |
| `obesity.csv` | WHO Global Health Observatory | 1980-2024 | % of adults 18+ (crude estimate), BMI 30 or more | 9,270 |
| `health-spending.csv` | WHO Global Health Expenditure Database, via World Bank | 2000-2023 | Current international $ (PPP) per person | 4,874 |

## Notes
- Each file covers many countries and some aggregates (World, income groups) with codes starting with `OWID_`. Only the 20 MENA countries are used.
- Join key: ISO country code (`Code`), not country name.
- Diabetes has only a few years per country (mainly 2011 and 2024), while obesity and spending are annual.
- Data is public and is used here for a portfolio project. Please check each source's licence before reusing it.
