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

## Screenshots
_To be completed._

## Repository structure
```
data/      CSV files (fact + dimensions)
python/    earth20_score.py – score calculation
powerbi/   report in .pbip format
docs/      documentation and screenshots (docs/img)
```

## How to run
_To be completed._
