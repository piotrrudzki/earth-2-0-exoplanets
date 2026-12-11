# Ziemia 2.0 – które egzoplanety są najbardziej podobne do Ziemi?

🇬🇧 [English version](README.md) | 🇵🇱 Polski

Dashboard Power BI (2 strony) o egzoplanetach z autorskim wskaźnikiem **R2.0 score**,
który porządkuje planety według podobieństwa do Ziemi.

> Projekt w trakcie budowy. Postęp prac: [CHANGELOG.md](CHANGELOG.md).

## Cel projektu
_Do uzupełnienia._

## Źródło danych
[NASA Exoplanet Archive](https://exoplanetarchive.ipac.caltech.edu/), przygotowane jako schemat gwiazdy w plikach CSV (`data/`).
Ustalenia i decyzje dotyczące jakości danych (wartości odstające, klasy widmowe, strefa umiarkowana): [docs/data-audit.md](docs/data-audit.md).

## Model danych
Schemat gwiazdy: tabela faktów `fact_exoplanet_metrics` (ziarno: planeta) i 4 wymiary:
`dim_planet`, `dim_star`, `dim_discovery`, `dim_calendar`.
| Z (wiele) | Do (jeden) | Klucz | Kierunek filtrowania |
|---|---|---|---|
| `fact_exoplanet_metrics` | `dim_planet` | `PlanetID` | jeden |
| `fact_exoplanet_metrics` | `dim_star` | `StarID` | jeden |
| `fact_exoplanet_metrics` | `dim_discovery` | `DiscoveryMethodID` | jeden |
| `fact_exoplanet_metrics` | `dim_calendar` | `DiscoveryYear` → `Year` | jeden |

Miary są w osobnej tabeli `_Measures`.

## R2.0 score
Wynik od 0 do 100, liczony w Pythonie (`python/earth20_score.py`) i ładowany do Power BI jako kolumna:

| Składnik | Punkty | Zasada |
|---|---|---|
| ESI | 50 | Earth Similarity Index (0–1) × 50 |
| Strefa umiarkowana | 25 | pełne punkty dla temperatury równowagowej 180–270 K, liniowy spadek do 0 w ciągu 50 K poza strefą |
| Typ planety | 15 | Terrestrial 15, Super-Earth 10, Sub-Neptune 3, Gas Giant 0 |
| Gwiazda | 10 | podobieństwo temperatury gwiazdy do Słońca (5778 K) |

Wagi i progi to założenia projektu, nie standard naukowy.

## Warstwa SQL (SQL Server)
Power BI czyta dane z **SQL Server Express**, a nie z plików CSV. Dane przechodzą przez warstwy:

**CSV → `stg` (staging) → `dw` (hurtownia) → `bi` (widoki) → Power BI**

| Skrypt | Co robi |
|---|---|
| `sql/01_create_database.sql` | baza `Earth20`, schematy `stg`, `dw`, `qa` |
| `sql/02_load_staging.sql` | tabele staging + `BULK INSERT` plików CSV |
| `sql/03_build_dw.sql` | czysty schemat gwiazdy z kluczami głównymi i obcymi, kolumny pochodne (klasa gwiazdy z `st_teff`, grupy metod, flagi jakości) |
| `sql/04_create_views.sql` | schemat `bi`: jeden widok na tabelę dla Power BI + płaski `vw_planet_profile` |
| `sql/05_data_quality_tests.sql` | procedura `qa.usp_run_tests`: 18 testów (liczba wierszy, duplikaty, sieroty, reguły wyniku), wyniki zapisywane w `qa.test_log` |
| `sql/06_analysis_queries.sql` | pytania analityczne z CTE i funkcjami okna (`LAG`, `ROW_NUMBER`, `RANK`, `PERCENTILE_CONT`, sumy narastające) |

Power BI czyta tylko widoki `bi`: raport jest oddzielony od fizycznych tabel.

## Zrzuty ekranu
_Do uzupełnienia._

## Struktura repozytorium
```
data/      pliki CSV (fakt + wymiary)
python/    earth20_score.py – obliczanie wskaźnika
sql/       skrypty SQL Server (staging, hurtownia, widoki, testy, analizy)
powerbi/   raport w formacie .pbip
docs/      dokumentacja i zrzuty ekranu (docs/img)
```

## Jak uruchomić
1. Zainstaluj SQL Server Express i SSMS.
2. Uruchom skrypty z `sql/` po kolei (01 → 05). W `02_load_staging.sql` ustaw `@DataFolder` na swój folder `data/`.
3. Otwórz `powerbi/Earth20.pbip` w Power BI Desktop. W razie potrzeby zmień parametry `pServer` (domyślnie `localhost\SQLEXPRESS`) i `pDatabase` (`Earth20`) w **Transform data → Edit parameters**, potem **Refresh**.
