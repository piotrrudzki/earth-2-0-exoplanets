# Data audit / Audyt danych

🇬🇧 English | 🇵🇱 polski poniżej

Date: 2026-12-08. Source: [NASA Exoplanet Archive](https://exoplanetarchive.ipac.caltech.edu/).
The exact archive table and download date are not recorded in the CSV files.

## Findings
| Table | Rows | Keys | Missing values |
|---|---|---|---|
| fact_exoplanet_metrics | 5650 (1 row = 1 planet) | PlanetID, StarID, DiscoveryMethodID, DiscoveryYear | none |
| dim_planet | 5650 | PlanetID (unique) | none |
| dim_star | 4218 | StarID (unique) | none |
| dim_discovery | 10 | DiscoveryMethodID (unique) | none |
| dim_calendar | 32 (years 1995–2026) | Year (unique) | none |

- No orphan keys: every fact row matches every dimension.
- `IsInHabitableZone` = 1 exactly when `pl_eqt` is between 180 and 270 K (235 planets, 159 of them gas giants).
- Outliers: 6 planets with `pl_eqt` > 3000 K, 50 with `pl_dens` > 30, 9 stars with `st_teff` < 2300 K or > 12 000 K.
- `SpectralClass` was inconsistent with `st_teff` for 10 of 4218 stars.

## Decisions
1. **Outliers are kept, not removed**, so the planet count matches the source catalogue.
   They are marked with `HasDataQualityFlag` (0/1):
   - fact: `pl_eqt` > 3000 K or `pl_dens` > 30
   - dim_star: `st_teff` < 2300 K or > 12 000 K
   Thresholds are our own project choice, not a NASA standard. The flag is used as a filter only in visuals distorted by outliers. None of the flagged planets is in the top 30 of the score.
2. **Spectral class is recalculated from `st_teff`** with one set of approximate thresholds:
   M < 3700 K, K 3700–5200 K, G 5200–6000 K, F/A/B/O ≥ 6000 K (changes 10 stars).
3. **The 180–270 K zone flag is kept** as a simple, transparent proxy and described as
   "temperate zone (pl_eqt proxy)", not a true habitable zone. How the score uses it is revised in stage 2.
4. **Data source:** NASA Exoplanet Archive.

---

# 🇵🇱 Audyt danych

Data: 2026-12-08. Źródło: [NASA Exoplanet Archive](https://exoplanetarchive.ipac.caltech.edu/).
Pliki CSV nie zapisują, z której tabeli archiwum i kiedy pobrano dane.

## Ustalenia
- Wszystkie klucze są unikalne, nie ma osieroconych wierszy ani braków danych.
- `IsInHabitableZone` = 1 dokładnie wtedy, gdy `pl_eqt` mieści się w 180–270 K (235 planet, w tym 159 gazowych olbrzymów).
- Wartości odstające: 6 planet z `pl_eqt` > 3000 K, 50 z `pl_dens` > 30, 9 gwiazd z `st_teff` < 2300 K lub > 12 000 K.
- `SpectralClass` nie zgadzała się z `st_teff` dla 10 z 4218 gwiazd.

## Decyzje
1. **Wartości odstające zostają**, żeby liczba planet zgadzała się z katalogiem źródłowym. Oznacza je flaga `HasDataQualityFlag` (0/1): w fakcie `pl_eqt` > 3000 K lub `pl_dens` > 30, w dim_star `st_teff` < 2300 K lub > 12 000 K. Progi to nasz wybór, nie standard NASA. Flaga służy jako filtr tylko na wykresach, które zniekształcają outliery. Żadna oznaczona planeta nie jest w top 30 wyniku.
2. **Klasa widmowa liczona od nowa z `st_teff`** według przybliżonych progów: M < 3700 K, K 3700–5200 K, G 5200–6000 K, F/A/B/O ≥ 6000 K (zmiana dla 10 gwiazd).
3. **Flaga strefy 180–270 K zostaje** jako prosty wskaźnik, opisany jako „strefa umiarkowana (proxy z pl_eqt)”, a nie prawdziwa ekosfera. Sposób użycia jej w wyniku poprawimy w etapie 2.
4. **Źródło danych:** NASA Exoplanet Archive.
