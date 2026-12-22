-- Dialect: SQLite
-- Diabetes, Obesity and Health Spending in MENA
-- Tables: mena_health_clean (Code, Country, Health_spend, Diabetes_pct, Obesity_pct,
--                            Diabetes_2011, Change_pts, Data_flag, Region)
--         obesity_clean (Entity, Code, Year, Obesity_pct)  -- annual, 1980-2024

-- Q1: Top 5 countries by diabetes percentage
SELECT Country, Region, Diabetes_pct
FROM mena_health_clean
ORDER BY Diabetes_pct DESC
LIMIT 5;

-- Q2: Average diabetes per region, largest to smallest
SELECT Region,
       COUNT(*) AS countries,
       ROUND(AVG(Diabetes_pct), 1) AS avg_diabetes
FROM mena_health_clean
GROUP BY Region
ORDER BY avg_diabetes DESC;

-- Q3: Each country compared with its own region average
-- (window function: keeps every row, unlike GROUP BY)
SELECT Country, Region, Diabetes_pct,
       ROUND(AVG(Diabetes_pct) OVER (PARTITION BY Region), 1) AS region_avg,
       ROUND(Diabetes_pct - AVG(Diabetes_pct) OVER (PARTITION BY Region), 1) AS diff_from_region
FROM mena_health_clean
ORDER BY diff_from_region DESC;

-- Q4: Rank in MENA and rank within region
SELECT Country, Region, Diabetes_pct,
       RANK() OVER (ORDER BY Diabetes_pct DESC) AS rank_mena,
       RANK() OVER (PARTITION BY Region ORDER BY Diabetes_pct DESC) AS rank_in_region
FROM mena_health_clean
ORDER BY Region, rank_in_region;

-- Q5: Obesity year over year with LAG
SELECT Entity, Year, Obesity_pct,
       LAG(Obesity_pct) OVER (PARTITION BY Code ORDER BY Year) AS prev_year,
       ROUND(Obesity_pct - LAG(Obesity_pct) OVER (PARTITION BY Code ORDER BY Year), 2) AS yoy_change
FROM obesity_clean
WHERE Code IN (SELECT Code FROM mena_health_clean)
ORDER BY Entity, Year;

-- Q6: Year-over-year obesity change for 2024 only
-- WHERE runs before window functions, so filter the year after the CTE
WITH yearly AS (
  SELECT Entity, Year, Obesity_pct,
         ROUND(Obesity_pct - LAG(Obesity_pct) OVER (PARTITION BY Code ORDER BY Year), 2) AS yoy_change
  FROM obesity_clean
  WHERE Code IN (SELECT Code FROM mena_health_clean)
)
SELECT * FROM yearly
WHERE Year = 2024
ORDER BY yoy_change DESC;

-- Q7: Country with the highest obesity each year (ROW_NUMBER)
WITH ranked AS (
  SELECT Year, Entity, Obesity_pct,
         ROW_NUMBER() OVER (PARTITION BY Year ORDER BY Obesity_pct DESC) AS rn
  FROM obesity_clean
  WHERE Code IN (SELECT Code FROM mena_health_clean)
)
SELECT Year, Entity, ROUND(Obesity_pct, 1) AS obesity_pct
FROM ranked
WHERE rn = 1
ORDER BY Year;

-- Q8: Do spending groups with "int-$" matter?
SELECT CASE WHEN Health_spend < 1000 THEN '1 Low (under $1,000)'
            WHEN Health_spend < 2500 THEN '2 Medium ($1,000-2,499)'
            ELSE '3 High ($2,500+)' END AS spend_group,
       COUNT(*) AS countries,
       ROUND(AVG(Diabetes_pct), 1) AS avg_diabetes,
       ROUND(AVG(Obesity_pct), 1) AS avg_obesity
FROM mena_health_clean
GROUP BY spend_group
ORDER BY spend_group;

-- Q9: High need, low spending (diabetes above MENA average, spending below MENA average)
SELECT Country, Region, Diabetes_pct, ROUND(Health_spend) AS spend_per_person
FROM mena_health_clean
WHERE Diabetes_pct > (SELECT AVG(Diabetes_pct) FROM mena_health_clean)
  AND Health_spend < (SELECT AVG(Health_spend) FROM mena_health_clean)
ORDER BY Diabetes_pct DESC;

-- Q10: Data quality check (expected: 20 rows, 20 countries, 0 missing values)
SELECT COUNT(*) AS row_count,
       COUNT(DISTINCT Code) AS countries,
       SUM(Diabetes_pct IS NULL) + SUM(Obesity_pct IS NULL) + SUM(Health_spend IS NULL) AS missing_values
FROM mena_health_clean;

-- Q11: Priority tiers (same rule as the Power BI "Priority Tier" column)
SELECT Country, Region, Diabetes_pct, ROUND(Health_spend) AS spend_per_person,
       CASE WHEN Health_spend < 0.5 * (SELECT AVG(Health_spend) FROM mena_health_clean)
            THEN 'Tier 1: Severe gap'
            ELSE 'Tier 2: Moderate/Borderline' END AS priority_tier
FROM mena_health_clean
WHERE Diabetes_pct > (SELECT AVG(Diabetes_pct) FROM mena_health_clean)
  AND Health_spend < (SELECT AVG(Health_spend) FROM mena_health_clean)
ORDER BY priority_tier, Diabetes_pct DESC;
