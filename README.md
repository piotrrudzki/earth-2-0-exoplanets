# Earth 2.0 – which exoplanets are most similar to Earth?

🇬🇧 English | 🇵🇱 [Wersja polska](README.pl.md)

A two-page Power BI dashboard about exoplanets with a custom **R2.0 score**
that ranks planets by how similar they are to Earth.

> Work in progress. See [CHANGELOG.md](CHANGELOG.md) for progress.

## Project goal
_To be completed._

## Data source
[NASA Exoplanet Archive](https://exoplanetarchive.ipac.caltech.edu/), prepared as a star schema in CSV files (`data/`).
Data quality findings and decisions (outliers, spectral classes, temperate zone): [docs/data-audit.md](docs/data-audit.md).

## Data model
Star schema: fact table `fact_exoplanet_metrics` (grain: one planet) and 4 dimensions:
`dim_planet`, `dim_star`, `dim_discovery`, `dim_calendar`.
| From (many) | To (one) | Key | Filter direction |
|---|---|---|---|
| `fact_exoplanet_metrics` | `dim_planet` | `PlanetID` | single |
| `fact_exoplanet_metrics` | `dim_star` | `StarID` | single |
| `fact_exoplanet_metrics` | `dim_discovery` | `DiscoveryMethodID` | single |
| `fact_exoplanet_metrics` | `dim_calendar` | `DiscoveryYear` → `Year` | single |

Measures are kept in a separate `_Measures` table.

## R2.0 score
Score from 0 to 100, calculated in Python (`python/earth20_score.py`) and loaded into Power BI as a column:

| Component | Points | Rule |
|---|---|---|
| ESI | 50 | Earth Similarity Index (0–1) × 50 |
| Temperate zone | 25 | full points for equilibrium temperature 180–270 K, linear fade to 0 within 50 K outside |
| Planet type | 15 | Terrestrial 15, Super-Earth 10, Sub-Neptune 3, Gas Giant 0 |
| Host star | 10 | similarity of star temperature to the Sun (5,778 K) |

Weights and thresholds are project assumptions, not a scientific standard.

## SQL layer (SQL Server)
Power BI reads the data from **SQL Server Express**, not from CSV files. Data flows through layers:

**CSV → `stg` (staging) → `dw` (data warehouse) → `bi` (views) → Power BI**

| Script | What it does |
|---|---|
| `sql/01_create_database.sql` | database `Earth20`, schemas `stg`, `dw`, `qa` |
| `sql/02_load_staging.sql` | staging tables + `BULK INSERT` of the CSV files |
| `sql/03_build_dw.sql` | clean star schema with primary/foreign keys, derived columns (spectral class from `st_teff`, method groups, data quality flags) |
| `sql/04_create_views.sql` | schema `bi`: one view per table for Power BI + flat `vw_planet_profile` |
| `sql/05_data_quality_tests.sql` | procedure `qa.usp_run_tests`: 18 tests (row counts, duplicates, orphans, score rules), results logged in `qa.test_log` |
| `sql/06_analysis_queries.sql` | analytical questions with CTEs and window functions (`LAG`, `ROW_NUMBER`, `RANK`, `PERCENTILE_CONT`, running totals) |

Power BI reads only the `bi` views: the report is decoupled from the physical tables.

## Screenshots
_To be completed._

## Repository structure
```
data/      CSV files (fact + dimensions)
python/    earth20_score.py – score calculation
sql/       SQL Server scripts (staging, warehouse, views, tests, analysis)
powerbi/   report in .pbip format
docs/      documentation and screenshots (docs/img)
```

## How to run
1. Install SQL Server Express and SSMS.
2. Run the scripts in `sql/` in order (01 → 05). In `02_load_staging.sql` set `@DataFolder` to your `data/` folder.
3. Open `powerbi/Earth20.pbip` in Power BI Desktop. If needed, change the parameters `pServer` (default `localhost\SQLEXPRESS`) and `pDatabase` (`Earth20`) in **Transform data → Edit parameters**, then **Refresh**.
