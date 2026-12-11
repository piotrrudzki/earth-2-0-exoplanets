/* =====================================================================
   Earth 2.0 - Stage 8: SQL layer
   02_load_staging.sql
   Creates staging tables (1:1 with the CSV files in data/) and loads them
   with BULK INSERT. Staging keeps the raw values - no cleaning here.
   Re-runnable: tables are emptied before each load.

   >>> Set @DataFolder to the data/ folder of the repo on your machine. <<<
   ===================================================================== */
USE Earth20;
GO

/* ---------- 1. Staging tables ---------- */
DROP TABLE IF EXISTS stg.dim_calendar;
CREATE TABLE stg.dim_calendar (
    [Year]   INT NOT NULL,
    Decade   INT NOT NULL
);

DROP TABLE IF EXISTS stg.dim_discovery;
CREATE TABLE stg.dim_discovery (
    discoverymethod    NVARCHAR(50) NOT NULL,
    DiscoveryMethodID  INT          NOT NULL
);

DROP TABLE IF EXISTS stg.dim_planet;
CREATE TABLE stg.dim_planet (
    pl_name      NVARCHAR(60) NOT NULL,
    PlanetClass  NVARCHAR(30) NOT NULL,
    PlanetID     INT          NOT NULL
);

DROP TABLE IF EXISTS stg.dim_star;
CREATE TABLE stg.dim_star (
    hostname       NVARCHAR(60) NOT NULL,
    st_teff        FLOAT        NOT NULL,
    SpectralClass  NVARCHAR(30) NOT NULL,
    sy_dist        FLOAT        NOT NULL,
    StarID         INT          NOT NULL
);

-- fact = output of python/earth20_score.py (v2 score)
DROP TABLE IF EXISTS stg.fact_exoplanet_metrics;
CREATE TABLE stg.fact_exoplanet_metrics (
    PlanetID            INT   NOT NULL,
    StarID              INT   NOT NULL,
    DiscoveryMethodID   INT   NOT NULL,
    DiscoveryYear       INT   NOT NULL,
    pl_rade             FLOAT NOT NULL,
    pl_bmasse           FLOAT NOT NULL,
    pl_dens             FLOAT NOT NULL,
    pl_eqt              FLOAT NOT NULL,
    IsInHabitableZone   INT   NOT NULL,
    esi_score           FLOAT NOT NULL,
    Earth20_Score       FLOAT NOT NULL,
    Earth20_EsiScore    FLOAT NOT NULL,
    Earth20_ZoneScore   FLOAT NOT NULL,
    Earth20_SizeScore   FLOAT NOT NULL,
    Earth20_StarScore   FLOAT NOT NULL
);
GO

/* ---------- 2. Load CSV files ---------- */
DECLARE @DataFolder NVARCHAR(400) = N'C:\Users\prudz\Desktop\EARTH 2.0 NEW PROJECT\data\';

DECLARE @files TABLE (tbl SYSNAME, csv NVARCHAR(200));
INSERT INTO @files VALUES
    (N'stg.dim_calendar',           N'dim_calendar.csv'),
    (N'stg.dim_discovery',          N'dim_discovery.csv'),
    (N'stg.dim_planet',             N'dim_planet.csv'),
    (N'stg.dim_star',               N'dim_star.csv'),
    (N'stg.fact_exoplanet_metrics', N'fact_exoplanet_metrics_scored.csv');

DECLARE @tbl SYSNAME, @csv NVARCHAR(200), @sql NVARCHAR(MAX);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT tbl, csv FROM @files;
OPEN c;
FETCH NEXT FROM c INTO @tbl, @csv;
WHILE @@FETCH_STATUS = 0
BEGIN
    -- BULK INSERT does not accept variables, so the statement is built as text
    SET @sql = N'TRUNCATE TABLE ' + @tbl + N';
BULK INSERT ' + @tbl + N'
FROM ''' + @DataFolder + @csv + N'''
WITH (FORMAT = ''CSV'', FIRSTROW = 2, FIELDTERMINATOR = '','',
      ROWTERMINATOR = ''\n'', CODEPAGE = ''65001'', TABLOCK);';
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM c INTO @tbl, @csv;
END
CLOSE c;
DEALLOCATE c;
GO

/* ---------- 3. Check: row counts must match the CSV files ---------- */
SELECT 'stg.dim_calendar'           AS table_name, COUNT(*) AS row_count, 32   AS expected FROM stg.dim_calendar
UNION ALL SELECT 'stg.dim_discovery',          COUNT(*), 10   FROM stg.dim_discovery
UNION ALL SELECT 'stg.dim_planet',             COUNT(*), 5650 FROM stg.dim_planet
UNION ALL SELECT 'stg.dim_star',               COUNT(*), 4218 FROM stg.dim_star
UNION ALL SELECT 'stg.fact_exoplanet_metrics', COUNT(*), 5650 FROM stg.fact_exoplanet_metrics;
GO
