/* =====================================================================
   Earth 2.0 - Stage 8: SQL layer
   06_analysis_queries.sql
   Analytical questions answered with SQL (CTEs + window functions).
   Run each query separately: select it and press F5.
   ===================================================================== */
USE Earth20;
GO

/* ---------------------------------------------------------------------
   Q1. How did discoveries develop over time?
   Per year: planets found, running total, change vs previous year,
   share of all discoveries, and the record year.
   Window functions: SUM() OVER (running total), LAG(), SUM() OVER ()
   --------------------------------------------------------------------- */
WITH per_year AS (
    SELECT DiscoveryYear, COUNT(*) AS planets
    FROM dw.fact_exoplanet_metrics
    GROUP BY DiscoveryYear
)
SELECT
    DiscoveryYear,
    planets,
    running_total   = SUM(planets) OVER (ORDER BY DiscoveryYear ROWS UNBOUNDED PRECEDING),
    change_vs_prev  = planets - LAG(planets) OVER (ORDER BY DiscoveryYear),
    share_of_all_pct = CAST(100.0 * planets / SUM(planets) OVER () AS DECIMAL(5,2)),
    is_record_year  = CASE WHEN planets = MAX(planets) OVER () THEN 1 ELSE 0 END
FROM per_year
ORDER BY DiscoveryYear;
GO

/* ---------------------------------------------------------------------
   Q2. Which discovery method dominated each decade?
   Share of each method within its decade, ranked inside the decade.
   Window functions: SUM() OVER (PARTITION BY), ROW_NUMBER()
   --------------------------------------------------------------------- */
WITH per_method AS (
    SELECT c.DecadeLabel, d.discoverymethod, COUNT(*) AS planets
    FROM dw.fact_exoplanet_metrics AS f
    JOIN dw.dim_calendar  AS c ON c.[Year] = f.DiscoveryYear
    JOIN dw.dim_discovery AS d ON d.DiscoveryMethodID = f.DiscoveryMethodID
    GROUP BY c.DecadeLabel, d.discoverymethod
), ranked AS (
    SELECT *,
        share_in_decade_pct = CAST(100.0 * planets / SUM(planets) OVER (PARTITION BY DecadeLabel) AS DECIMAL(5,1)),
        rn = ROW_NUMBER() OVER (PARTITION BY DecadeLabel ORDER BY planets DESC)
    FROM per_method
)
SELECT DecadeLabel, discoverymethod AS top_method, planets, share_in_decade_pct
FROM ranked
WHERE rn = 1
ORDER BY DecadeLabel;
GO

/* ---------------------------------------------------------------------
   Q3. Top 3 most Earth-like planets in each planet type.
   Window function: ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)
   --------------------------------------------------------------------- */
WITH ranked AS (
    SELECT
        p.PlanetClass,
        p.PlanetClassOrder,
        p.pl_name,
        f.Earth20_Score,
        rank_in_type = ROW_NUMBER() OVER (PARTITION BY p.PlanetClass ORDER BY f.Earth20_Score DESC)
    FROM dw.fact_exoplanet_metrics AS f
    JOIN dw.dim_planet AS p ON p.PlanetID = f.PlanetID
)
SELECT PlanetClass, rank_in_type, pl_name, Earth20_Score
FROM ranked
WHERE rank_in_type <= 3
ORDER BY PlanetClassOrder, rank_in_type;
GO

/* ---------------------------------------------------------------------
   Q4. Do red dwarfs (M) really give better Earth 2.0 candidates?
   Count, median and max R2.0 score per star class, plus the best planet.
   Window functions: PERCENTILE_CONT() (median), FIRST_VALUE()
   --------------------------------------------------------------------- */
WITH base AS (
    SELECT
        s.SpectralClass,
        s.SpectralClassOrder,
        p.pl_name,
        f.Earth20_Score,
        median_score = PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.Earth20_Score)
                       OVER (PARTITION BY s.SpectralClass),
        best_planet  = FIRST_VALUE(p.pl_name)
                       OVER (PARTITION BY s.SpectralClass ORDER BY f.Earth20_Score DESC)
    FROM dw.fact_exoplanet_metrics AS f
    JOIN dw.dim_star   AS s ON s.StarID   = f.StarID
    JOIN dw.dim_planet AS p ON p.PlanetID = f.PlanetID
)
SELECT
    SpectralClass,
    planets      = COUNT(*),
    share_pct    = CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)),
    median_score = CAST(MAX(median_score) AS DECIMAL(5,2)),
    max_score    = MAX(Earth20_Score),
    best_planet  = MAX(best_planet)
FROM base
GROUP BY SpectralClass, SpectralClassOrder
ORDER BY SpectralClassOrder;
GO

/* ---------------------------------------------------------------------
   Q5. Which strong candidates (R2.0 >= 80) are closest to us?
   Distance sy_dist from the NASA Exoplanet Archive (parsecs).
   Window functions: RANK() overall + DENSE_RANK() by distance
   --------------------------------------------------------------------- */
WITH scored AS (
    SELECT
        p.pl_name,
        s.hostname,
        s.SpectralClass,
        s.sy_dist,
        f.Earth20_Score,
        score_rank = RANK() OVER (ORDER BY f.Earth20_Score DESC)
    FROM dw.fact_exoplanet_metrics AS f
    JOIN dw.dim_planet AS p ON p.PlanetID = f.PlanetID
    JOIN dw.dim_star   AS s ON s.StarID   = f.StarID
)
SELECT
    distance_rank = DENSE_RANK() OVER (ORDER BY sy_dist),
    pl_name,
    hostname,
    sy_dist_pc = CAST(sy_dist AS DECIMAL(8,2)),
    Earth20_Score,
    score_rank,
    SpectralClass
FROM scored
WHERE Earth20_Score >= 80
ORDER BY sy_dist, Earth20_Score DESC;
GO

/* ---------------------------------------------------------------------
   Q6. Score bands: how many planets are real Earth 2.0 candidates?
   CASE bands + share of total with SUM() OVER (); flagged data excluded.
   --------------------------------------------------------------------- */
WITH banded AS (
    SELECT
        band = CASE
                   WHEN Earth20_Score >= 80 THEN '1. 80-100 strong candidate'
                   WHEN Earth20_Score >= 60 THEN '2. 60-80 partial match'
                   WHEN Earth20_Score >= 40 THEN '3. 40-60 weak match'
                   ELSE                          '4. 0-40 not Earth-like'
               END
    FROM dw.fact_exoplanet_metrics
    WHERE HasDataQualityFlag = 0
)
SELECT
    band,
    planets   = COUNT(*),
    share_pct = CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2))
FROM banded
GROUP BY band
ORDER BY band;
GO
