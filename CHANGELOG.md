# Changelog

🇬🇧 English first, 🇵🇱 Polish translation below each entry.

## 2026-12-08
### Done
- Reviewed the data files and `earth20_score.py` (structure, keys, missing values).
- Created the repository structure: `data/`, `python/`, `powerbi/`, `docs/`.
- Renamed CSV files to snake_case and fixed file paths in the script.
- Created the public GitHub repository; README in English and Polish.

### Decisions
- Data model: star schema, 1 fact table + 4 dimensions, many-to-one relationships, single-direction filtering.
- Documentation: English first, Polish translation (`README.pl.md`).
- Data audit (stage 1 closed): outliers kept and flagged with `HasDataQualityFlag`; spectral class recalculated from `st_teff`; 180–270 K zone flag kept as a proxy; source: NASA Exoplanet Archive. Details: `docs/data-audit.md`.
- R2.0 score v2 (stage 2): ESI 50 + temperate zone 25 (linear fade 50 K outside 180–270 K) + planet type 15 + star temperature 10. Calculated in Python (`python/earth20_score.py`) and loaded as a column; output: `data/fact_exoplanet_metrics_scored.csv`.

### Next
- Stage 3: Power Query – load data, data types, `HasDataQualityFlag`, spectral class.

<details>
<summary>🇵🇱 Wersja polska</summary>

### Zrobione
- Przegląd plików danych i skryptu `earth20_score.py` (struktura, klucze, braki).
- Utworzona struktura repozytorium: `data/`, `python/`, `powerbi/`, `docs/`.
- Ujednolicone nazwy plików CSV (snake_case) i poprawione ścieżki w skrypcie.
- Utworzone publiczne repozytorium na GitHubie; README po angielsku i po polsku.

### Decyzje
- Model danych: schemat gwiazdy, 1 fakt + 4 wymiary, relacje wiele do jednego, filtrowanie jednokierunkowe.
- Dokumentacja: najpierw angielski, potem tłumaczenie polskie (`README.pl.md`).
- Audyt danych (etap 1 zamknięty): outliery zostają i dostają flagę `HasDataQualityFlag`; klasa widmowa liczona z `st_teff`; flaga strefy 180–270 K zostaje jako proxy; źródło: NASA Exoplanet Archive. Szczegóły: `docs/data-audit.md`.
- R2.0 score v2 (etap 2): ESI 50 + strefa umiarkowana 25 (liniowy spadek w ciągu 50 K poza 180–270 K) + typ planety 15 + temperatura gwiazdy 10. Liczony w Pythonie (`python/earth20_score.py`) i ładowany jako kolumna; wynik: `data/fact_exoplanet_metrics_scored.csv`.

### Co dalej
- Etap 3: Power Query – import danych, typy, `HasDataQualityFlag`, klasa widmowa.
</details>
