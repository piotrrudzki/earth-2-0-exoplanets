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
_Diagram and relationship description – to be completed._

## R2.0 score
_Description of the score – to be completed after stage 2._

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
