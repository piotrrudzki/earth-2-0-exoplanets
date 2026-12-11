/* =====================================================================
   Earth 2.0 - Stage 8: SQL layer
   04_create_views.sql
   Reporting layer for Power BI: schema bi with one view per table.
   Power BI reads ONLY these views, never the dw tables directly:
     - the report is decoupled from the physical tables (dw can change,
       the view contract stays the same),
     - views expose only the columns the report needs,
     - BIT flags are cast to INT, so existing DAX (= 1 / = 0) keeps working.
   Re-runnable: CREATE OR ALTER.
   ===================================================================== */
USE Earth20;
GO

IF SCHEMA_ID(N'bi') IS NULL EXEC (N'CREATE SCHEMA bi');
GO

CREATE OR ALTER VIEW bi.vw_dim_calendar AS
SELECT
    [Year],
    Decade,
    DecadeLabel
FROM dw.dim_calendar;
GO

CREATE OR ALTER VIEW bi.vw_dim_discovery AS
SELECT
    DiscoveryMethodID,
    discoverymethod,
    MethodGroup,
    MethodGroupOrder = CAST(MethodGroupOrder AS INT)
FROM dw.dim_discovery;
GO

CREATE OR ALTER VIEW bi.vw_dim_planet AS
SELECT
    PlanetID,
    pl_name,
    PlanetClass,
    PlanetClassOrder = CAST(PlanetClassOrder AS INT)
FROM dw.dim_planet;
GO

CREATE OR ALTER VIEW bi.vw_dim_star AS
SELECT
    StarID,
    hostname,
    st_teff,
    sy_dist,
    SpectralClass,
    SpectralClassOrder = CAST(SpectralClassOrder AS INT),
    HasDataQualityFlag = CAST(HasDataQualityFlag AS INT)
FROM dw.dim_star;
GO

CREATE OR ALTER VIEW bi.vw_fact_exoplanet_metrics AS
SELECT
    PlanetID,
    StarID,
    DiscoveryMethodID,
    DiscoveryYear,
    pl_rade,
    pl_bmasse,
    pl_dens,
    pl_eqt,
    IsInTemperateZone  = CAST(IsInTemperateZone AS INT),
    esi_score,
    Earth20_Score      = CAST(Earth20_Score     AS FLOAT),
    Earth20_EsiScore   = CAST(Earth20_EsiScore  AS FLOAT),
    Earth20_ZoneScore  = CAST(Earth20_ZoneScore AS FLOAT),
    Earth20_SizeScore  = CAST(Earth20_SizeScore AS FLOAT),
    Earth20_StarScore  = CAST(Earth20_StarScore AS FLOAT),
    HasDataQualityFlag = CAST(HasDataQualityFlag AS INT)
FROM dw.fact_exoplanet_metrics;
GO

/* Flat analysis view: one row per planet with all attributes and its rank.
   Handy for ad-hoc SQL questions (not used by the star-schema report). */
CREATE OR ALTER VIEW bi.vw_planet_profile AS
SELECT
    p.PlanetID,
    p.pl_name,
    p.PlanetClass,
    s.hostname,
    s.SpectralClass,
    s.sy_dist,
    d.discoverymethod,
    d.MethodGroup,
    f.DiscoveryYear,
    f.pl_rade,
    f.pl_bmasse,
    f.pl_eqt,
    f.IsInTemperateZone,
    f.Earth20_Score,
    ScoreRank = RANK() OVER (ORDER BY f.Earth20_Score DESC),
    HasDataQualityFlag = CASE WHEN f.HasDataQualityFlag = 1 OR s.HasDataQualityFlag = 1 THEN 1 ELSE 0 END
FROM dw.fact_exoplanet_metrics AS f
JOIN dw.dim_planet    AS p ON p.PlanetID          = f.PlanetID
JOIN dw.dim_star      AS s ON s.StarID            = f.StarID
JOIN dw.dim_discovery AS d ON d.DiscoveryMethodID = f.DiscoveryMethodID;
GO

/* ---------- Check ---------- */
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.VIEWS
WHERE TABLE_SCHEMA = 'bi'
ORDER BY TABLE_NAME;

SELECT TOP (10) ScoreRank, pl_name, PlanetClass, SpectralClass, Earth20_Score
FROM bi.vw_planet_profile
ORDER BY ScoreRank;
GO
