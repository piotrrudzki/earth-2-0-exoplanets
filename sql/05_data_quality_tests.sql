/* =====================================================================
   Earth 2.0 - Stage 8: SQL layer
   05_data_quality_tests.sql
   Data quality tests as a stored procedure: qa.usp_run_tests.
   Every test counts "bad" rows:
     severity ERROR -> must be 0, otherwise status FAIL
     severity INFO  -> known, documented issue; count is only reported
   Each run is saved in qa.test_log (history of checks).
   Usage after loading new data:  EXEC qa.usp_run_tests;
   ===================================================================== */
USE Earth20;
GO

IF OBJECT_ID(N'qa.test_log') IS NULL
CREATE TABLE qa.test_log (
    run_id      INT           NOT NULL,
    run_at      DATETIME2(0)  NOT NULL,
    test_name   VARCHAR(100)  NOT NULL,
    layer       VARCHAR(10)   NOT NULL,
    severity    VARCHAR(10)   NOT NULL,
    bad_rows    INT           NOT NULL,
    status      VARCHAR(10)   NOT NULL
);
GO

CREATE OR ALTER PROCEDURE qa.usp_run_tests
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @run_id INT = (SELECT ISNULL(MAX(run_id), 0) + 1 FROM qa.test_log);
    DECLARE @t TABLE (test_name VARCHAR(100), layer VARCHAR(10), severity VARCHAR(10), bad_rows INT);

    /* ---------- 1. Completeness: staging vs dw row counts ---------- */
    INSERT INTO @t SELECT 'Row count stg = dw (planets)', 'dw', 'ERROR',
        ABS((SELECT COUNT(*) FROM stg.fact_exoplanet_metrics) - (SELECT COUNT(*) FROM dw.fact_exoplanet_metrics));
    INSERT INTO @t SELECT 'Row count stg = dw (stars)', 'dw', 'ERROR',
        ABS((SELECT COUNT(*) FROM stg.dim_star) - (SELECT COUNT(*) FROM dw.dim_star));

    /* ---------- 2. Uniqueness: duplicate keys in staging ---------- */
    INSERT INTO @t SELECT 'Duplicate PlanetID in dim_planet', 'stg', 'ERROR', COUNT(*)
        FROM (SELECT PlanetID FROM stg.dim_planet GROUP BY PlanetID HAVING COUNT(*) > 1) AS x;
    INSERT INTO @t SELECT 'Duplicate StarID in dim_star', 'stg', 'ERROR', COUNT(*)
        FROM (SELECT StarID FROM stg.dim_star GROUP BY StarID HAVING COUNT(*) > 1) AS x;
    INSERT INTO @t SELECT 'Duplicate planet name', 'stg', 'ERROR', COUNT(*)
        FROM (SELECT pl_name FROM stg.dim_planet GROUP BY pl_name HAVING COUNT(*) > 1) AS x;
    INSERT INTO @t SELECT 'Duplicate PlanetID in fact (grain = 1 row per planet)', 'stg', 'ERROR', COUNT(*)
        FROM (SELECT PlanetID FROM stg.fact_exoplanet_metrics GROUP BY PlanetID HAVING COUNT(*) > 1) AS x;

    /* ---------- 3. Referential integrity: orphans in staging (LEFT JOIN ... IS NULL) ---------- */
    INSERT INTO @t SELECT 'Orphan fact -> dim_planet', 'stg', 'ERROR', COUNT(*)
        FROM stg.fact_exoplanet_metrics AS f LEFT JOIN stg.dim_planet AS d ON d.PlanetID = f.PlanetID WHERE d.PlanetID IS NULL;
    INSERT INTO @t SELECT 'Orphan fact -> dim_star', 'stg', 'ERROR', COUNT(*)
        FROM stg.fact_exoplanet_metrics AS f LEFT JOIN stg.dim_star AS d ON d.StarID = f.StarID WHERE d.StarID IS NULL;
    INSERT INTO @t SELECT 'Orphan fact -> dim_discovery', 'stg', 'ERROR', COUNT(*)
        FROM stg.fact_exoplanet_metrics AS f LEFT JOIN stg.dim_discovery AS d ON d.DiscoveryMethodID = f.DiscoveryMethodID WHERE d.DiscoveryMethodID IS NULL;
    INSERT INTO @t SELECT 'Orphan fact -> dim_calendar', 'stg', 'ERROR', COUNT(*)
        FROM stg.fact_exoplanet_metrics AS f LEFT JOIN stg.dim_calendar AS d ON d.[Year] = f.DiscoveryYear WHERE d.[Year] IS NULL;

    /* ---------- 4. Validity: R2.0 score rules ---------- */
    INSERT INTO @t SELECT 'R2.0 score outside 0-100', 'dw', 'ERROR', COUNT(*)
        FROM dw.fact_exoplanet_metrics WHERE Earth20_Score NOT BETWEEN 0 AND 100;
    INSERT INTO @t SELECT 'Score component above its max (50/25/15/10)', 'dw', 'ERROR', COUNT(*)
        FROM dw.fact_exoplanet_metrics
        WHERE Earth20_EsiScore > 50 OR Earth20_ZoneScore > 25 OR Earth20_SizeScore > 15 OR Earth20_StarScore > 10
           OR Earth20_EsiScore < 0 OR Earth20_ZoneScore < 0 OR Earth20_SizeScore < 0 OR Earth20_StarScore < 0;
    INSERT INTO @t SELECT 'Score <> sum of components (tolerance 0.05)', 'dw', 'ERROR', COUNT(*)
        FROM dw.fact_exoplanet_metrics
        WHERE ABS(Earth20_Score - (Earth20_EsiScore + Earth20_ZoneScore + Earth20_SizeScore + Earth20_StarScore)) > 0.05;
    INSERT INTO @t SELECT 'IsInTemperateZone <> (pl_eqt between 180 and 270 K)', 'dw', 'ERROR', COUNT(*)
        FROM dw.fact_exoplanet_metrics
        WHERE IsInTemperateZone <> CASE WHEN pl_eqt BETWEEN 180 AND 270 THEN 1 ELSE 0 END;
    INSERT INTO @t SELECT 'Non-positive radius, mass or temperature', 'dw', 'ERROR', COUNT(*)
        FROM dw.fact_exoplanet_metrics WHERE pl_rade <= 0 OR pl_bmasse <= 0 OR pl_eqt <= 0;

    /* ---------- 5. Known issues (documented in docs/data-audit.md) ---------- */
    INSERT INTO @t SELECT 'Planets with data quality flag (pl_eqt > 3000 or pl_dens > 30)', 'dw', 'INFO', COUNT(*)
        FROM dw.fact_exoplanet_metrics WHERE HasDataQualityFlag = 1;
    INSERT INTO @t SELECT 'Stars with data quality flag (st_teff < 2300 or > 12000)', 'dw', 'INFO', COUNT(*)
        FROM dw.dim_star WHERE HasDataQualityFlag = 1;
    INSERT INTO @t SELECT 'Stars whose spectral class changed after recalculation', 'dw', 'INFO', COUNT(*)
        FROM stg.dim_star AS s JOIN dw.dim_star AS d ON d.StarID = s.StarID
        WHERE s.SpectralClass <> d.SpectralClass;

    /* ---------- Save and show results ---------- */
    INSERT INTO qa.test_log (run_id, run_at, test_name, layer, severity, bad_rows, status)
    SELECT @run_id, SYSDATETIME(), test_name, layer, severity, bad_rows,
           CASE WHEN severity = 'INFO' THEN 'INFO'
                WHEN bad_rows = 0      THEN 'PASS'
                ELSE 'FAIL' END
    FROM @t;

    SELECT test_name, layer, severity, bad_rows, status
    FROM qa.test_log
    WHERE run_id = @run_id
    ORDER BY CASE status WHEN 'FAIL' THEN 1 WHEN 'INFO' THEN 3 ELSE 2 END, test_name;

    SELECT run_id   = @run_id,
           tests    = COUNT(*),
           passed   = SUM(CASE WHEN status = 'PASS' THEN 1 ELSE 0 END),
           failed   = SUM(CASE WHEN status = 'FAIL' THEN 1 ELSE 0 END),
           info     = SUM(CASE WHEN status = 'INFO' THEN 1 ELSE 0 END)
    FROM qa.test_log
    WHERE run_id = @run_id;
END
GO

EXEC qa.usp_run_tests;
GO
