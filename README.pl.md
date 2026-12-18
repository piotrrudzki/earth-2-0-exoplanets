# Ziemia 2.0 – które egzoplanety są najbardziej podobne do Ziemi?

🇬🇧 [English version](README.md) | 🇵🇱 Polski

Dashboard Power BI (2 strony) o egzoplanetach z autorskim wskaźnikiem **R2.0 score**,
który porządkuje planety według podobieństwa do Ziemi.

**Technologie:** SQL Server (T-SQL) · Python (pandas, numpy, matplotlib) · Power BI (Power Query, DAX, PBIP) · Git

Historia projektu: [CHANGELOG.md](CHANGELOG.md).

## Cel projektu
Znaleźć egzoplanety najbardziej podobne do Ziemi i pokazać to w czytelnym dashboardzie – od początku do końca, jak w prawdziwym projekcie BI:
audyt danych → hurtownia w SQL Server z testami jakości → autorski wskaźnik w Pythonie → model gwiazdy i DAX w Power BI → klasteryzacja, która weryfikuje typy planet wyznaczone regułami.

## Najważniejsze wnioski
1. **Najlepsi kandydaci na Ziemię 2.0 krążą wokół czerwonych karłów.** Cała top 8 według R2.0 krąży wokół gwiazd typu M (prowadzi TOI-700 d z wynikiem 92.98). Pierwsza planeta przy gwieździe typu G jak Słońce, Kepler-452 b, jest na 9. miejscu. Gwiazdy M to tylko 6.8% planet, a mediana R2.0 wynosi dla nich 43.0, a dla gwiazd G 30.1.
2. **Prawdziwi kandydaci są rzadcy.** Tylko 25 z 5 594 planet (bez danych z flagą) ma wynik 80 lub więcej.
3. **Niektórzy są blisko.** Najbliższy silny kandydat (R2.0 ≥ 80) to Proxima Cen b – 1.30 pc, wynik 85.47.
4. **Odkrycia wystrzeliły dzięki misjom tranzytowym.** Rekordowy rok to 2016 (1 468 planet); metoda tranzytu dominuje w latach 2010. (86% odkryć) i 2020. (76%), a w latach 2000. dominowała prędkość radialna (78%).
5. **„Umiarkowana” nie znaczy „podobna do Ziemi”.** 159 z 235 planet w strefie 180–270 K to gazowe olbrzymy – sama temperatura nie wystarcza, dlatego R2.0 daje też punkty za rozmiar.
6. **Klasteryzacja: typy małych planet to umowa, olbrzymy dzielą się według temperatury.** k-means (k = 3) łączy Terrestrial, Super-Earth i Sub-Neptune w jedną ciągłą grupę, a olbrzymy dzieli na *chłodne* (mediana ~226 K) i *gorące* (~1 250 K). Zgodność z typami z reguł: ARI 0.36.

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

## Klasteryzacja (k-means)
Notebook: [`python/planet_clustering.ipynb`](python/planet_clustering.ipynb). Pytanie: czy algorytm znajdzie te same grupy co typy `PlanetClass` wyznaczone regułami (tylko na podstawie promienia)?

* Cechy: log10 promienia, masy i temperatury równowagowej, ustandaryzowane (z-score); bez danych z flagą (5 587 planet).
* k wybrane metodą łokcia i miarą silhouette → **k = 3** (silhouette 0.559; 0.393 dla k = 4).
* k-means, silhouette i ARI napisane w numpy ([`python/kmeans_numpy.py`](python/kmeans_numpy.py)), bo Windows Smart App Control zablokował skompilowane moduły scikit-learn na komputerze autora; wyniki sprawdzone ze scikit-learn (identyczne dla k = 2–8).
* Wynik zapisany w SQL Server (`dw.planet_cluster`) i użyty w Power BI jako slicer *Cluster (k-means)*.

| Klaster | Planety | Mediana promienia | Mediana temperatury | Mediana R2.0 |
|---|---|---|---|---|
| Small planets | 3 771 | 2.2 R⊕ | 752 K | 33.3 |
| Cool giants | 681 | 12.9 R⊕ | 226 K | 29.8 |
| Hot giants | 1 135 | 12.9 R⊕ | 1 250 K | 14.7 |

![Wybór k](docs/img/clustering_choose_k.png)
![Klastry](docs/img/clustering_clusters.png)
![Klastry a PlanetClass](docs/img/clustering_vs_planetclass.png)

## Zrzuty ekranu
**Strona 1 – Overview:** KPI, odkrycia w czasie, metody odkryć, typy planet i klasy gwiazd.

![Overview](docs/img/dashboard_overview.png)

**Strona 2 – Where is Earth?:** top 8 według R2.0, wykres promień × temperatura ze strefą umiarkowaną, karta wybranej planety w porównaniu z Ziemią.

![Where is Earth?](docs/img/dashboard_where_is_earth.png)

## Struktura repozytorium
```
data/      pliki CSV (fakt + wymiary)
python/    earth20_score.py – obliczanie wskaźnika; planet_clustering.ipynb + kmeans_numpy.py – klasteryzacja
sql/       skrypty SQL Server (staging, hurtownia, widoki, testy, analizy)
powerbi/   raport w formacie .pbip
docs/      dokumentacja i zrzuty ekranu (docs/img)
```

## Jak uruchomić
1. Zainstaluj SQL Server Express i SSMS.
2. Uruchom skrypty z `sql/` po kolei (01 → 05, potem 07). W `02_load_staging.sql` ustaw `@DataFolder` na swój folder `data/`.
3. Otwórz `powerbi/Earth20.pbip` w Power BI Desktop. W razie potrzeby zmień parametry `pServer` (domyślnie `localhost\SQLEXPRESS`) i `pDatabase` (`Earth20`) w **Transform data → Edit parameters**, potem **Refresh**.
