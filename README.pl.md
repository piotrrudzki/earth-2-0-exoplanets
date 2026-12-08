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
_Diagram i opis relacji – do uzupełnienia._

## R2.0 score
_Opis wskaźnika – do uzupełnienia po etapie 2._

## Zrzuty ekranu
_Do uzupełnienia._

## Struktura repozytorium
```
data/      pliki CSV (fakt + wymiary)
python/    earth20_score.py – obliczanie wskaźnika
powerbi/   raport w formacie .pbip
docs/      dokumentacja i zrzuty ekranu (docs/img)
```

## Jak uruchomić
_Do uzupełnienia._
