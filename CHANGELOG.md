# Changelog

🇬🇧 English first, 🇵🇱 Polish translation below each entry.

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
