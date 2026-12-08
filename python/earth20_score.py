"""Obliczenie Earth20_Score (port kolumny obliczeniowej DAX do Pythona).

Earth20_Score (R2.0 score) = ROUND(EsiScore + ZoneScore + SizeScore + StarScore, 2)

Składowe (max 100 pkt), wersja 2:
    EsiScore  : 50 pkt - Earth Similarity Index przeskalowany z [0, 1]
    ZoneScore : 25 pkt - pl_eqt w strefie 180-270 K; poza nią liniowy spadek do 0
                         w odległości 50 K (bez skoku 0/30 na granicy)
    SizeScore : 15 pkt - typ planety: Terrestrial 15, Super-Earth 10,
                         Sub-Neptune 3, Gas Giant 0
    StarScore : 10 pkt - podobieństwo temperatury gwiazdy do Słońca (5778 K)

Wagi, progi i punkty za typ planety to założenia projektu, nie standard naukowy.

Wszystkie nazwy kolumn są parametrami - po zmianie nazw w Power Query wystarczy
podmienić argumenty wywołania, bez ruszania logiki obliczeń.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
import pandas as pd

SUN_TEFF_K: float = 5778.0
W_ESI: float = 50.0
W_ZONE: float = 25.0
W_SIZE: float = 15.0
W_STAR: float = 10.0

ZONE_MIN_K: float = 180.0      # granice strefy umiarkowanej (proxy z pl_eqt)
ZONE_MAX_K: float = 270.0
ZONE_FADE_K: float = 50.0      # po ilu K poza strefą ZoneScore spada do 0

SIZE_POINTS: dict[str, float] = {
    "Terrestrial": 15.0,
    "Super-Earth": 10.0,
    "Sub-Neptune": 3.0,
    "Gas Giant": 0.0,
}


def _require_columns(df: pd.DataFrame, required: dict[str, str], table_name: str) -> None:
    """Sprawdza obecność kolumn i rzuca czytelny błąd zamiast gołego KeyError.

    Args:
        df: Sprawdzana ramka.
        required: Mapowanie {rola: nazwa_kolumny} do raportowania.
        table_name: Nazwa tabeli do komunikatu błędu.

    Raises:
        KeyError: Gdy brakuje którejkolwiek kolumny - komunikat zawiera brakujące
            nazwy oraz listę faktycznie dostępnych kolumn.
    """
    missing = {role: col for role, col in required.items() if col not in df.columns}
    if missing:
        raise KeyError(
            f"W tabeli '{table_name}' brakuje kolumn: {missing}. "
            f"Dostępne kolumny: {list(df.columns)}. "
            f"Jeśli zmieniłeś nazwy w Power Query - podaj je jako argumenty funkcji."
        )


def compute_earth20_score(
    fact: pd.DataFrame,
    dim_star: pd.DataFrame,
    dim_planet: pd.DataFrame,
    *,
    key_col: str = "StarID",
    teff_col: str = "st_teff",
    planet_key_col: str = "PlanetID",
    class_col: str = "PlanetClass",
    eqt_col: str = "pl_eqt",
    esi_col: str = "esi_score",
    keep_components: bool = True,
    prefix: str = "Earth20_",
) -> pd.DataFrame:
    """Dokłada kolumnę ``Earth20_Score`` (opcjonalnie ze składowymi) do tabeli faktów.

    Args:
        fact: Tabela faktów (ziarno: planeta).
        dim_star: Wymiar gwiazd - klucz ``key_col`` musi być unikalny.
        dim_planet: Wymiar planet - klucz ``planet_key_col`` musi być unikalny.
        key_col: Klucz relacji fakt -> wymiar gwiazd.
        teff_col: Kolumna z temperaturą efektywną gwiazdy [K] w ``dim_star``.
        planet_key_col: Klucz relacji fakt -> wymiar planet.
        class_col: Kolumna z typem planety w ``dim_planet``.
        eqt_col: Temperatura równowagowa planety [K] w ``fact``.
        esi_col: Kolumna ESI w zakresie [0, 1] w ``fact``.
        keep_components: Czy zachować kolumny składowe.
        prefix: Prefiks kolumn wynikowych. Domyślny 'Earth20_' odróżnia ważony
            komponent 'Earth20_EsiScore' (0-30) od surowego wsadu 'esi_score'
            (0-1) i grupuje wszystkie cztery kolumny w panelu pól Power BI.

    Returns:
        Kopia ``fact`` wzbogacona o ``{prefix}Score`` (i składowe, jeśli włączone):
        ``Earth20_EsiScore`` (0-50), ``Earth20_ZoneScore`` (0-25),
        ``Earth20_SizeScore`` (0-15), ``Earth20_StarScore`` (0-10),
        ``Earth20_Score`` (0-100).

    Raises:
        KeyError: Gdy brakuje wymaganych kolumn.
        ValueError: Gdy klucz wymiaru nie jest unikalny, gdy typy kluczy
            są niezgodne, lub gdy join nie dopasował żadnego wiersza.
    """
    _require_columns(
        fact,
        {"klucz": key_col, "klucz planety": planet_key_col, "temp. planety": eqt_col, "esi": esi_col},
        "fact",
    )
    _require_columns(dim_star, {"klucz": key_col, "temperatura": teff_col}, "dim_star")
    _require_columns(dim_planet, {"klucz": planet_key_col, "typ": class_col}, "dim_planet")

    if dim_star[key_col].duplicated().any():
        raise ValueError(f"dim_star ma zduplikowane '{key_col}' - merge rozdmuchałby fakty.")
    if dim_planet[planet_key_col].duplicated().any():
        raise ValueError(f"dim_planet ma zduplikowane '{planet_key_col}' - merge rozdmuchałby fakty.")

    # Usuń wyniki z poprzedniego przebiegu, żeby nie mieszać starej i nowej wersji.
    fact = fact.drop(columns=[c for c in fact.columns if c.startswith(prefix)])

    # PUŁAPKA: Power Query potrafi wyeksportować ten sam klucz raz jako liczbę,
    # raz jako tekst. Merge wtedy NIE rzuca błędu, tylko nie dopasowuje niczego -
    # i cichaczem zwraca StarScore = 0 dla wszystkich wierszy. Sprawdzamy jawnie.
    if fact[key_col].dtype != dim_star[key_col].dtype:
        raise ValueError(
            f"Niezgodne typy klucza '{key_col}': fact={fact[key_col].dtype}, "
            f"dim_star={dim_star[key_col].dtype}. Ujednolić przed mergem "
            f"(np. .astype('int64')), inaczej join po cichu nic nie dopasuje."
        )

    out = fact.merge(
        dim_star[[key_col, teff_col]],
        on=key_col,
        how="left",        # odpowiednik RELATED(); brak dopasowania -> NaN
        validate="m:1",    # twarda kontrola kardynalności
        suffixes=("", "_dim"),
    )

    matched = out[teff_col].notna().sum()
    if matched == 0:
        raise ValueError(
            f"Join po '{key_col}' nie dopasował ani jednego wiersza - sprawdź klucze."
        )
    if matched < len(out):
        # Ostrzeżenie, nie błąd: pojedyncze braki są dopuszczalne i dadzą StarScore = 0.
        print(f"UWAGA: {len(out) - matched} z {len(out)} wierszy bez dopasowania w dim_star.")

    out = out.merge(
        dim_planet[[planet_key_col, class_col]],
        on=planet_key_col,
        how="left",
        validate="m:1",
        suffixes=("", "_dim"),
    )

    # EsiScore: COALESCE(ESI, 0) * 50
    esi_score = out[esi_col].fillna(0.0).to_numpy(dtype="float64") * W_ESI

    # ZoneScore: 25 pkt w strefie 180-270 K, poza nią liniowy spadek do 0 w ciągu 50 K
    eqt = out[eqt_col].to_numpy(dtype="float64")
    dist_k = np.where(eqt < ZONE_MIN_K, ZONE_MIN_K - eqt, np.where(eqt > ZONE_MAX_K, eqt - ZONE_MAX_K, 0.0))
    zone_score = np.clip(1.0 - dist_k / ZONE_FADE_K, 0.0, None) * W_ZONE
    zone_score = np.nan_to_num(zone_score, nan=0.0)

    # SizeScore: punkty za typ planety (nieznany typ -> 0)
    size_score = out[class_col].map(SIZE_POINTS).fillna(0.0).to_numpy(dtype="float64")

    # StarScore: MAX(0, 1 - ABS(StarTemp - 5778) / 5778) * 10
    teff = out[teff_col].to_numpy(dtype="float64")
    star_score = np.clip(1.0 - np.abs(teff - SUN_TEFF_K) / SUN_TEFF_K, 0.0, None) * W_STAR
    star_score = np.nan_to_num(star_score, nan=0.0)

    out[f"{prefix}Score"] = np.round(esi_score + zone_score + size_score + star_score, 2)

    if keep_components:
        out[f"{prefix}EsiScore"] = np.round(esi_score, 2)
        out[f"{prefix}ZoneScore"] = np.round(zone_score, 2)
        out[f"{prefix}SizeScore"] = size_score
        out[f"{prefix}StarScore"] = np.round(star_score, 2)

    return out.drop(columns=[teff_col, class_col])


def main() -> None:
    """Wczytuje CSV, liczy score i zapisuje wynik."""
    base = Path(__file__).resolve().parent.parent / "data"
    fact = pd.read_csv(base / "fact_exoplanet_metrics.csv")
    dim_star = pd.read_csv(base / "dim_star.csv")
    dim_planet = pd.read_csv(base / "dim_planet.csv")

    result = compute_earth20_score(fact, dim_star, dim_planet)
    result.to_csv(base / "fact_exoplanet_metrics_scored.csv", index=False)
    print(result["Earth20_Score"].describe())
    print(result.filter(like="Earth20_").head())


if __name__ == "__main__":
    main()
