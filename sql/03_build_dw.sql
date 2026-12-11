/* =====================================================================
   Earth 2.0 - Stage 8: SQL layer
   03_build_dw.sql
   Builds the clean star schema in schema dw from the staging tables.
   Moves the Power Query / calculated-column logic into SQL:
     - dim_calendar:  DecadeLabel ("1990s")
     - dim_discovery: MethodGroup + MethodGroupOrder (top 4 methods + "Other")
     - dim_planet:    PlanetClassOrder
     - dim_star:      SpectralClass recalculated from st_teff (M<3700, K<5200,
                      G<6000, F/A/B/O>=6000) + SpectralClassOrder + quality flag
     - fact:          IsInHabitableZone renamed to IsInTemperateZone + quality flag
   Primary keys and foreign keys enforce the star schema.
   Measurements stay FLOAT (same precision as the CSV); scores are DECIMAL(5,2).
   Re-runnable: drops the fact first, then the dimensions.
   ===================================================================== */
USE Earth20;
GO

DROP TABLE IF EXISTS dw.fact_exoplanet_metrics;
DROP TABLE IF EXISTS dw.dim_calendar;
DROP TABLE IF EXISTS dw.dim_discovery;
DROP TABLE IF EXISTS dw.dim_planet;
DROP TABLE IF EXISTS dw.dim_star;
GO

/* ---------- Dimensions ---------- */
CREATE TABLE dw.dim_calendar (
    [Year]       INT         NOT NULL CONSTRAINT PK_dim_calendar PRIMARY KEY,
    Decade       INT         NOT NULL,
    DecadeLabel  VARCHAR(10) NOT NULL
);

CREATE TABLE dw.dim_discovery (
    DiscoveryMethodID  INT          NOT NULL CONSTRAINT PK_dim_discovery PRIMARY KEY,
    discoverymethod    VARCHAR(50)  NOT NULL,
    MethodGroup        VARCHAR(30)  NOT NULL,
    MethodGroupOrder   TINYINT      NOT NULL
);

CREATE TABLE dw.dim_planet (
    PlanetID          INT          NOT NULL CONSTRAINT PK_dim_planet PRIMARY KEY,
    pl_name           VARCHAR(60)  NOT NULL CONSTRAINT UQ_dim_planet_name UNIQUE,
    PlanetClass       VARCHAR(20)  NOT NULL,
    PlanetClassOrder  TINYINT      NOT NULL
);

CREATE TABLE dw.dim_star (
    StarID              INT           NOT NULL CONSTRAINT PK_dim_star PRIMARY KEY,
    hostname            VARCHAR(60)   NOT NULL,
    st_teff             FLOAT         NOT NULL,
    sy_dist             FLOAT         NOT NULL,
    SpectralClass       VARCHAR(30)   NOT NULL,
    SpectralClassOrder  TINYINT       NOT NULL,
    HasDataQualityFlag  BIT           NOT NULL
);

/* ---------- Fact ---------- */
CREATE TABLE dw.fact_exoplanet_metrics (
    PlanetID            INT           NOT NULL CONSTRAINT PK_fact_exoplanet_metrics PRIMARY KEY,
    StarID              INT           NOT NULL CONSTRAINT FK_fact_star      REFERENCES dw.dim_star (StarID),
    DiscoveryMethodID   INT           NOT NULL CONSTRAINT FK_fact_discovery REFERENCES dw.dim_discovery (DiscoveryMethodID),
    DiscoveryYear       INT           NOT NULL CONSTRAINT FK_fact_calendar  REFERENCES dw.dim_calendar ([Year]),
    pl_rade             FLOAT         NOT NULL,
    pl_bmasse           FLOAT         NOT NULL,
    pl_dens             FLOAT         NOT NULL,
    pl_eqt              FLOAT         NOT NULL,
    IsInTemperateZone   BIT           NOT NULL,
    esi_score           FLOAT         NOT NULL,
    Earth20_Score       DECIMAL(5,2)  NOT NULL,
    Earth20_EsiScore    DECIMAL(5,2)  NOT NULL,
    Earth20_ZoneScore   DECIMAL(5,2)  NOT NULL,
    Earth20_SizeScore   DECIMAL(5,2)  NOT NULL,
    Earth20_StarScore   DECIMAL(5,2)  NOT NULL,
    HasDataQualityFlag  BIT           NOT NULL,
    CONSTRAINT FK_fact_planet FOREIGN KEY (PlanetID) REFERENCES dw.dim_planet (PlanetID)
);
GO

/* ---------- Load ---------- */
INSERT INTO dw.dim_calendar ([Year], Decade, DecadeLabel)
SELECT [Year], Decade, CONCAT(Decade, 's')
FROM stg.dim_calendar;

INSERT INTO dw.dim_discovery (DiscoveryMethodID, discoverymethod, MethodGroup, MethodGroupOrder)
SELECT
    DiscoveryMethodID,
    discoverymethod,
    CASE discoverymethod
        WHEN 'Transit'                   THEN 'Transit'
        WHEN 'Radial Velocity'           THEN 'Radial Velocity'
        WHEN 'Imaging'                   THEN 'Imaging'
        WHEN 'Transit Timing Variations' THEN 'Transit Timing Var.'
        ELSE 'Other (6 methods)'
    END,
    CASE discoverymethod
        WHEN 'Transit'                   THEN 1
        WHEN 'Radial Velocity'           THEN 2
        WHEN 'Imaging'                   THEN 3
        WHEN 'Transit Timing Variations' THEN 4
        ELSE 5
    END
FROM stg.dim_discovery;

INSERT INTO dw.dim_planet (PlanetID, pl_name, PlanetClass, PlanetClassOrder)
SELECT
    PlanetID,
    pl_name,
    PlanetClass,
    CASE PlanetClass
        WHEN 'Terrestrial' THEN 1
        WHEN 'Super-Earth' THEN 2
        WHEN 'Sub-Neptune' THEN 3
        ELSE 4
    END
FROM stg.dim_planet;

INSERT INTO dw.dim_star (StarID, hostname, st_teff, sy_dist, SpectralClass, SpectralClassOrder, HasDataQualityFlag)
SELECT
    StarID,
    hostname,
    st_teff,
    sy_dist,
    CASE
        WHEN st_teff < 3700 THEN 'M (Red Dwarf)'
        WHEN st_teff < 5200 THEN 'K (Orange Dwarf)'
        WHEN st_teff < 6000 THEN 'G (Yellow Dwarf)'
        ELSE 'F/A/B/O (Hot Star)'
    END,
    CASE
        WHEN st_teff < 3700 THEN 1
        WHEN st_teff < 5200 THEN 2
        WHEN st_teff < 6000 THEN 3
        ELSE 4
    END,
    CASE WHEN st_teff < 2300 OR st_teff > 12000 THEN 1 ELSE 0 END
FROM stg.dim_star;

INSERT INTO dw.fact_exoplanet_metrics (
    PlanetID, StarID, DiscoveryMethodID, DiscoveryYear,
    pl_rade, pl_bmasse, pl_dens, pl_eqt, IsInTemperateZone, esi_score,
    Earth20_Score, Earth20_EsiScore, Earth20_ZoneScore, Earth20_SizeScore, Earth20_StarScore,
    HasDataQualityFlag)
SELECT
    PlanetID, StarID, DiscoveryMethodID, DiscoveryYear,
    pl_rade, pl_bmasse, pl_dens, pl_eqt, IsInHabitableZone, esi_score,
    Earth20_Score, Earth20_EsiScore, Earth20_ZoneScore, Earth20_SizeScore, Earth20_StarScore,
    CASE WHEN pl_eqt > 3000 OR pl_dens > 30 THEN 1 ELSE 0 END
FROM stg.fact_exoplanet_metrics;
GO

/* ---------- Check ---------- */
SELECT 'dw.dim_calendar' AS table_name, COUNT(*) AS row_count, 32 AS expected FROM dw.dim_calendar
UNION ALL SELECT 'dw.dim_discovery',          COUNT(*), 10   FROM dw.dim_discovery
UNION ALL SELECT 'dw.dim_planet',             COUNT(*), 5650 FROM dw.dim_planet
UNION ALL SELECT 'dw.dim_star',               COUNT(*), 4218 FROM dw.dim_star
UNION ALL SELECT 'dw.fact_exoplanet_metrics', COUNT(*), 5650 FROM dw.fact_exoplanet_metrics;

-- Top 3 by R2.0 score (expected: TOI-700 d 92.98, TOI-700 e 91.79, Wolf 1069 b 90.05)
SELECT TOP (3) p.pl_name, f.Earth20_Score, s.SpectralClass
FROM dw.fact_exoplanet_metrics AS f
JOIN dw.dim_planet AS p ON p.PlanetID = f.PlanetID
JOIN dw.dim_star   AS s ON s.StarID   = f.StarID
ORDER BY f.Earth20_Score DESC;
GO
