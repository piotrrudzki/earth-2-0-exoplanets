# Earth 2.0 – which exoplanets are most similar to Earth?

🇬🇧 English | 🇵🇱 [Wersja polska](README.pl.md)

A two-page Power BI dashboard about exoplanets with a custom **R2.0 score**
that ranks planets by how similar they are to Earth.

**Tech stack:** SQL Server (T-SQL) · Python (pandas, numpy, matplotlib) · Power BI (Power Query, DAX, PBIP) · Git

Project history: [CHANGELOG.md](CHANGELOG.md).

## Project goal
Find the exoplanets most similar to Earth and show it in a clear dashboard – end to end, like a real BI project:
data audit → SQL Server warehouse with data quality tests → custom score in Python → star-schema model and DAX in Power BI → clustering to validate the rule-based planet types.

## Key insights
1. **The best Earth 2.0 candidates orbit red dwarfs.** All top 8 planets by R2.0 score orbit M-type stars (TOI-700 d leads with 92.98). The first planet around a Sun-like G star, Kepler-452 b, ranks #9. M stars host only 6.8% of the planets, yet their median R2.0 score is 43.0 vs 30.1 for G stars.
2. **Real candidates are rare.** Only 25 of 5,594 planets (flagged data excluded) score 80 or more.
3. **Some are close.** The nearest strong candidate (R2.0 ≥ 80) is Proxima Cen b – 1.30 pc away, score 85.47.
4. **Discoveries exploded with transit missions.** 2016 is the record year (1,468 planets); transit dominates the 2010s (86% of discoveries) and the 2020s (76%), radial velocity dominated the 2000s (78%).
5. **"Temperate" is not "Earth-like".** 159 of 235 planets in the 180–270 K zone are gas giants – temperature alone does not find Earth 2.0, which is why the R2.0 score also rewards size.
6. **Clustering: small-planet types are a convention, giants split by temperature.** k-means (k = 3) puts Terrestrial, Super-Earth and Sub-Neptune into one continuous group, and splits giants into *cool* (median ~226 K) and *hot* (~1,250 K). Agreement with the rule-based types: ARI 0.36.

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

## Clustering (k-means)
Notebook: [`python/planet_clustering.ipynb`](python/planet_clustering.ipynb). Question: does an algorithm find the same groups as the rule-based `PlanetClass` (which uses radius only)?

* Features: log10 of radius, mass and equilibrium temperature, standardised (z-score); flagged data excluded (5,587 planets).
* k chosen with the elbow method and silhouette score → **k = 3** (silhouette 0.559; 0.393 for k = 4).
* k-means, silhouette and ARI are implemented in numpy ([`python/kmeans_numpy.py`](python/kmeans_numpy.py)), because Windows Smart App Control blocked the compiled scikit-learn modules on the author's machine; results were validated against scikit-learn (identical for k = 2–8).
* The result is saved to SQL Server (`dw.planet_cluster`) and used in Power BI as the *Cluster (k-means)* slicer.

| Cluster | Planets | Median radius | Median temperature | Median R2.0 |
|---|---|---|---|---|
| Small planets | 3,771 | 2.2 R⊕ | 752 K | 33.3 |
| Cool giants | 681 | 12.9 R⊕ | 226 K | 29.8 |
| Hot giants | 1,135 | 12.9 R⊕ | 1,250 K | 14.7 |

![Choosing k](docs/img/clustering_choose_k.png)
![Clusters](docs/img/clustering_clusters.png)
![Clusters vs PlanetClass](docs/img/clustering_vs_planetclass.png)

## Screenshots
**Page 1 – Overview:** KPIs, discoveries over time, discovery methods, planet types and host star classes.

![Overview](docs/img/dashboard_overview.png)

**Page 2 – Where is Earth?:** top 8 by R2.0 score, radius × temperature scatter with the temperate zone, selected planet card compared with Earth.

![Where is Earth?](docs/img/dashboard_where_is_earth.png)

## Repository structure
```
data/      CSV files (fact + dimensions)
python/    earth20_score.py – score calculation; planet_clustering.ipynb + kmeans_numpy.py – clustering
sql/       SQL Server scripts (staging, warehouse, views, tests, analysis)
powerbi/   report in .pbip format
docs/      documentation and screenshots (docs/img)
```

## How to run
1. Install SQL Server Express and SSMS.
2. Run the scripts in `sql/` in order (01 → 05, then 07). In `02_load_staging.sql` set `@DataFolder` to your `data/` folder.
3. Open `powerbi/Earth20.pbip` in Power BI Desktop. If needed, change the parameters `pServer` (default `localhost\SQLEXPRESS`) and `pDatabase` (`Earth20`) in **Transform data → Edit parameters**, then **Refresh**.
