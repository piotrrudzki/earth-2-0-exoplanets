# Changelog

🇬🇧 English first, 🇵🇱 Polish translation below each entry.

## 2026-12-18
### Done
- Power BI: `Cluster` column (k-means) in `dim_planet` and a *Cluster (k-means)* slicer on page 1.
- KPI cards use text measures `Planets KPI` / `Host Stars KPI` (`FORMAT(…, "#,0")`), so the thousands separator is a comma regardless of Windows regional settings.
- README (EN + PL): project goal, tech stack, 6 key insights, clustering section with charts, dashboard screenshots, how to run.
- Stage 9 (clustering) and stage 10 (insights + documentation) closed.

### Decisions
- Publication without Power BI Service (requires a work or school account): the dashboard is presented with screenshots in the README; the `.pbip` project can be opened in Power BI Desktop.

### Future work
- NASA Exoplanet Archive API (TAP, table `pscomppars`) for automatic refresh; ESI would have to be calculated in the pipeline, because the archive does not provide it.
- Check whether giant radii of ~12–13 R⊕ are estimated from mass rather than measured.

<details>
<summary>🇵🇱 Wersja polska</summary>

### Zrobione
- Power BI: kolumna `Cluster` (k-means) w `dim_planet` i slicer *Cluster (k-means)* na stronie 1.
- Karty KPI używają miar tekstowych `Planets KPI` / `Host Stars KPI` (`FORMAT(…, "#,0")`), więc separatorem tysięcy jest przecinek niezależnie od ustawień regionalnych Windows.
- README (EN + PL): cel projektu, technologie, 6 najważniejszych wniosków, sekcja klasteryzacji z wykresami, zrzuty dashboardu, jak uruchomić.
- Etap 9 (klasteryzacja) i etap 10 (wnioski + dokumentacja) zamknięte.

### Decyzje
- Publikacja bez Power BI Service (wymaga konta firmowego lub szkolnego): dashboard pokazany na zrzutach w README; projekt `.pbip` można otworzyć w Power BI Desktop.

### Przyszłe kroki
- API NASA Exoplanet Archive (TAP, tabela `pscomppars`) do automatycznego odświeżania; ESI trzeba by liczyć w pipeline, bo archiwum go nie udostępnia.
- Sprawdzić, czy promienie olbrzymów ~12–13 R⊕ są szacowane z masy, a nie mierzone.
</details>

## 2026-12-13
### Done
- Stage 9 (clustering), notebook `python/planet_clustering.ipynb`: data loaded from SQL Server views with `pyodbc`, features log10(radius, mass, equilibrium temperature) + z-score, k chosen with elbow and silhouette (k = 3, silhouette 0.559).
- k-means, silhouette and Adjusted Rand Index implemented in numpy (`python/kmeans_numpy.py`) and validated against scikit-learn (identical inertia, silhouette and ARI for k = 2–8).
- Clusters: Small planets (3,771), Cool giants (681, median ~226 K), Hot giants (1,135, median ~1,250 K). Agreement with rule-based `PlanetClass`: ARI 0.36.
- Result saved to SQL Server (`dw.planet_cluster`, `sql/07_planet_clusters.sql`) and exposed as `Cluster` in `bi.vw_dim_planet`; planets with a data quality flag = "Not clustered" (63).
- Charts in `docs/img/clustering_*.png`.

### Decisions
- Windows Smart App Control blocks compiled modules of SQLAlchemy and scikit-learn on the author's machine: plain `pyodbc` for SQL, own numpy implementation for k-means.
- k = 3 (highest silhouette) instead of forcing k = 4 to match `PlanetClass`.

### Findings
- Terrestrial, Super-Earth and Sub-Neptune form one continuous group: the radius thresholds are a convention, not a natural gap in the data.
- Giants split by temperature (hot vs cool), which `PlanetClass` does not capture.
- Many giants share a radius of ~12–13 R⊕, likely estimated from mass rather than measured (to verify).

### Next
- Add `Cluster` to the Power BI model and a visual; walk through `kmeans_numpy.py`.
- Stage 10: Key insights, README, screenshots.

<details>
<summary>🇵🇱 Wersja polska</summary>

### Zrobione
- Etap 9 (klasteryzacja), notebook `python/planet_clustering.ipynb`: dane z widoków SQL Server przez `pyodbc`, cechy log10(promień, masa, temperatura równowagowa) + standaryzacja, k wybrane metodą łokcia i silhouette (k = 3, silhouette 0.559).
- k-means, silhouette i Adjusted Rand Index napisane w numpy (`python/kmeans_numpy.py`) i sprawdzone ze scikit-learn (identyczne inertia, silhouette i ARI dla k = 2–8).
- Klastry: Small planets (3 771), Cool giants (681, mediana ~226 K), Hot giants (1 135, mediana ~1 250 K). Zgodność z `PlanetClass`: ARI 0.36.
- Wynik zapisany w SQL Server (`dw.planet_cluster`, `sql/07_planet_clusters.sql`) i dostępny jako `Cluster` w `bi.vw_dim_planet`; planety z flagą jakości = „Not clustered” (63).
- Wykresy w `docs/img/clustering_*.png`.

### Decyzje
- Windows Smart App Control blokuje skompilowane moduły SQLAlchemy i scikit-learn na komputerze autora: czysty `pyodbc` do SQL, własna implementacja k-means w numpy.
- k = 3 (najwyższe silhouette) zamiast wymuszania k = 4 pod `PlanetClass`.

### Wnioski
- Terrestrial, Super-Earth i Sub-Neptune tworzą jedną ciągłą grupę: progi promienia to konwencja, a nie naturalna przerwa w danych.
- Olbrzymy dzielą się według temperatury (gorące i chłodne), czego `PlanetClass` nie uwzględnia.
- Wiele olbrzymów ma promień ~12–13 R⊕, prawdopodobnie oszacowany z masy, a nie zmierzony (do sprawdzenia).

### Co dalej
- Dodać `Cluster` do modelu Power BI i wizualizację; omówić `kmeans_numpy.py`.
- Etap 10: Key insights, README, zrzuty ekranu.
</details>

## 2026-12-11
### Done
- Page 2 "Selected planet" card: three SVG images drawn by DAX measures (`Planet Card SVG Left/Middle/Right`): planet name, type, star and R2.0 score; 2×2 tiles with score components; comparison with Earth (radius, mass, density, equilibrium temperature, star temperature) as bars with an Earth marker. Default = planet #1 by R2.0 score (`Card Planet ID` with TOPN), clicking a planet in the ranking or scatter changes it.
- Page 2 slicers "Star class" and "Planet type" (same style and position as on page 1).
- Insight text: all top 8 planets orbit red dwarfs (M-type); the first planet around a Sun-like G star, Kepler-452 b, ranks #9.
- Stage 7 (dashboard) closed.
- Stage 8 (SQL layer): database `Earth20` on SQL Server Express with layers `stg` → `dw` → `bi` (scripts `sql/01`–`06`): staging load with BULK INSERT, star schema with PK/FK and derived columns, reporting views, 18 data quality tests in `qa.usp_run_tests` (15 pass, 0 fail, 3 info), analytical queries with window functions.
- Power BI now reads the `bi` views (parameters `pServer`, `pDatabase`) instead of CSV files; Power Query steps and DAX columns `MethodGroup`/`MethodGroupOrder` moved to SQL.

### Decisions
- Card built as SVG images in tables instead of Card (new) visuals: full control over layout, matches the mockup.
- Helper measures `Sel …` kept: they feed the SVG measures.
- Transformations live in SQL (one place), Power BI only reads views; measurements stay FLOAT to keep CSV precision.

### Next
- Stage 9: k-means clustering of planets in Python, compared with the rule-based planet types.

<details>
<summary>🇵🇱 Wersja polska</summary>

### Zrobione
- Karta „Selected planet” na stronie 2: trzy obrazy SVG rysowane miarami DAX (`Planet Card SVG Left/Middle/Right`): nazwa planety, typ, gwiazda i wynik R2.0; kafelki 2×2 ze składnikami wyniku; porównanie z Ziemią (promień, masa, gęstość, temperatura równowagowa, temperatura gwiazdy) jako paski ze znacznikiem Ziemi. Domyślnie planeta nr 1 wg R2.0 (`Card Planet ID` z TOPN), kliknięcie planety w rankingu lub na wykresie ją zmienia.
- Slicery „Star class” i „Planet type” na stronie 2 (styl i miejsce jak na stronie 1).
- Tekst z wnioskiem: cała top 8 krąży wokół czerwonych karłów (typ M); pierwsza planeta przy gwieździe typu G jak Słońce, Kepler-452 b, jest na 9. miejscu.
- Etap 7 (dashboard) zamknięty.
- Etap 8 (warstwa SQL): baza `Earth20` w SQL Server Express z warstwami `stg` → `dw` → `bi` (skrypty `sql/01`–`06`): ładowanie staging przez BULK INSERT, schemat gwiazdy z PK/FK i kolumnami pochodnymi, widoki raportowe, 18 testów jakości w `qa.usp_run_tests` (15 PASS, 0 FAIL, 3 INFO), zapytania analityczne z funkcjami okna.
- Power BI czyta teraz widoki `bi` (parametry `pServer`, `pDatabase`) zamiast plików CSV; kroki Power Query i kolumny DAX `MethodGroup`/`MethodGroupOrder` przeniesione do SQL.

### Decyzje
- Karta zbudowana z obrazów SVG w tabelach zamiast wizuali Card (new): pełna kontrola nad układem, zgodność z makietą.
- Miary pomocnicze `Sel …` zostają: zasilają miary SVG.
- Transformacje są w SQL (jedno miejsce), Power BI tylko czyta widoki; pomiary zostają jako FLOAT, żeby zachować precyzję z CSV.

### Co dalej
- Etap 9: klasteryzacja k-means planet w Pythonie, porównanie z typami planet wyznaczonymi regułami.
</details>

## 2026-12-10
### Done
- Page 1 "Overview" finished: method slicer uses grouped methods (`MethodGroup`), Edit interactions (slicers don't filter their own chart), fixed year axis 1994–2027, cumulative axis from 0, KPIs show 0 instead of blank, `Discovery Years` shows one year when min = max.
- Page 2 started: score measures (`R2.0 Score`, `ESI/Zone/Size/Star Points`, `Planet Rank` with RANKX).
- Ranking "Top 8 by R2.0 score": table with a stacked score bar drawn as an SVG image by a DAX measure (`Score Bar SVG`, data category Image URL), star class letter colored by measure, Top N filter, sort locked.
- Scatter "Where is Earth?": equilibrium temperature × radius (≤ 2.5 R⊕, 100–450 K, flagged data excluded), temperate zone lines at 180/270 K, Earth lines at 255 K and 1 R⊕, top 8 highlighted in gold and larger.

### Decisions
- Earth is shown as the intersection of reference lines, not as a data row (adding it would change KPIs and the ranking).
- Star class letter uses `RELATED` through the fact table, because filters do not flow from `dim_planet` to `dim_star` (single-direction relationships).

### Next
- Page 2: "Selected planet" card (default = planet #1), slicers, insight text.
- Final review, screenshots and README.

<details>
<summary>🇵🇱 Wersja polska</summary>

### Zrobione
- Strona 1 „Overview” zamknięta: slicer metod na grupach (`MethodGroup`), Edit interactions (slicery nie filtrują własnego wykresu), stała oś lat 1994–2027, oś narastająca od 0, KPI pokazują 0 zamiast pustych, `Discovery Years` pokazuje jeden rok, gdy min = max.
- Strona 2 rozpoczęta: miary wyniku (`R2.0 Score`, `ESI/Zone/Size/Star Points`, `Planet Rank` z RANKX).
- Ranking „Top 8 by R2.0 score”: tabela z paskiem składników rysowanym jako obraz SVG przez miarę DAX (`Score Bar SVG`, kategoria Image URL), litera klasy gwiazdy kolorowana miarą, filtr Top N, zablokowane sortowanie.
- Wykres „Where is Earth?”: temperatura równowagowa × promień (≤ 2.5 R⊕, 100–450 K, bez danych z flagą), linie strefy 180/270 K, linie Ziemi 255 K i 1 R⊕, top 8 wyróżnione na złoto i większe.

### Decyzje
- Ziemia pokazana jako przecięcie linii referencyjnych, a nie jako wiersz danych (zmieniłaby KPI i ranking).
- Litera klasy gwiazdy liczona przez `RELATED` w tabeli faktów, bo filtr nie przechodzi z `dim_planet` do `dim_star` (relacje jednokierunkowe).

### Co dalej
- Strona 2: karta „Selected planet” (domyślnie planeta nr 1), slicery, tekst z wnioskiem.
- Końcowy przegląd, zrzuty ekranu i README.
</details>

## 2026-12-09
### Done
- Stage 5 (DAX): measure table `_Measures` with KPI measures: `Planets`, `Host Stars`, `Terrestrial Planets` / `%`, `Temperate Zone Planets` / `%`, `Discovery Methods`, `Discovery Years`, `Planets Cumulative`, shares (`Method Share`, `Planet Type Share`, `Star Class Share`) and label measures for charts.
- Report theme (`powerbi/theme/earth20-theme.json`) and dark page backgrounds.
- Page 1 "Overview" built: title, 3 slicers (decade, discovery method, planet type), 5 KPI cards, discoveries per year with cumulative total (peak years highlighted), discovery methods, planet types, host star spectral classes.

### Decisions
- Small discovery methods grouped into "Other (6 methods)" (`MethodGroup` column) for readability.
- Share measures remove filters from both the class column and its sort-by column (otherwise every segment shows 100%).
- Star class colors follow real star colors: cool M dwarfs red, hot F/A/B/O stars blue.
- Number format locale set to English (United States).

### Next
- Finish page 1: Edit interactions for slicers, KPIs show 0 instead of blank, final check.
- Page 2 "Earth 2.0": ranking by R2.0 score, "Where is Earth?" scatter, planet details.

<details>
<summary>🇵🇱 Wersja polska</summary>

### Zrobione
- Etap 5 (DAX): tabela miar `_Measures` z miarami KPI: `Planets`, `Host Stars`, `Terrestrial Planets` / `%`, `Temperate Zone Planets` / `%`, `Discovery Methods`, `Discovery Years`, `Planets Cumulative`, udziały (`Method Share`, `Planet Type Share`, `Star Class Share`) i miary etykiet do wykresów.
- Motyw raportu (`powerbi/theme/earth20-theme.json`) i ciemne tła stron.
- Strona 1 „Overview”: tytuł, 3 slicery (dekada, metoda odkrycia, typ planety), 5 kart KPI, odkrycia w latach z sumą narastającą (wyróżnione lata szczytowe), metody odkryć, typy planet, klasy widmowe gwiazd.

### Decyzje
- Małe metody odkryć zgrupowane w „Other (6 methods)” (kolumna `MethodGroup`) dla czytelności.
- Miary udziałów zdejmują filtr z kolumny klasy i z kolumny sortującej (inaczej każdy fragment pokazuje 100%).
- Kolory klas gwiazd odpowiadają rzeczywistym barwom: zimne karły M czerwone, gorące F/A/B/O niebieskie.
- Format liczb: English (United States).

### Co dalej
- Domknięcie strony 1: Edit interactions dla slicerów, KPI pokazują 0 zamiast pustych, końcowe sprawdzenie.
- Strona 2 „Earth 2.0”: ranking wg R2.0 score, wykres „Where is Earth?”, szczegóły planety.
</details>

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
- Power Query (stage 3): parameter `pDataFolder`, `en-US` culture, `IsInHabitableZone` renamed to `IsInTemperateZone`, `HasDataQualityFlag`, spectral class recalculated, sort helper columns. Saved as `powerbi/Earth20.pbip`.
- Data model (stage 4): 4 relationships fact → dimension (many-to-one, single direction), autodetect off, default summarization off, fact keys hidden, sort by column for planet class, spectral class and decade.

### Next
- Stage 5: DAX measures.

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
- Power Query (etap 3): parametr `pDataFolder`, kultura `en-US`, `IsInHabitableZone` → `IsInTemperateZone`, `HasDataQualityFlag`, klasa widmowa liczona od nowa, kolumny pomocnicze do sortowania. Zapis jako `powerbi/Earth20.pbip`.
- Model danych (etap 4): 4 relacje fakt → wymiar (wiele do jednego, jeden kierunek), autowykrywanie wyłączone, domyślne sumowanie wyłączone, klucze w fakcie ukryte, sortowanie po kolumnie dla typu planety, klasy widmowej i dekady.

### Co dalej
- Etap 5: miary DAX.
</details>
