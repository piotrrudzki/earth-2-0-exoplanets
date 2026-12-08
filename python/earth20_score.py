"""Obliczenie Earth20_Score (port kolumny obliczeniowej DAX do Pythona).

Zastępuje kolumnę obliczeniową Power BI:
    Earth20_Score = ROUND(TempScore + HabScore + EsiScore, 2)

Składowe (max 100 pkt):
    TempScore : 40 pkt - podobieństwo temperatury gwiazdy macierzystej do Słońca (5778 K)
    HabScore  : 30 pkt - planeta w ekosferze (strefie zamieszkiwalnej)
    EsiScore  : 30 pkt - Earth Similarity Index przeskalowany z [0, 1]

Wszystkie nazwy kolumn są parametrami - po zmianie nazw w Power Query wystarczy
podmienić argumenty wywołania, bez ruszania logiki obliczeń.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
import pandas as pd

SUN_TEFF_K: float = 5778.0
W_TEMP: float = 40.0
W_HAB: float = 30.0
W_ESI: float = 30.0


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
    *,
    key_col: str = "StarID",
    teff_col: str = "st_teff",
    hz_col: str = "IsInHabitableZone",
    esi_col: str = "esi_score",
    keep_components: bool = True,
    prefix: str = "Earth20_",
) -> pd.DataFrame:
    """Dokłada kolumnę ``Earth20_Score`` (opcjonalnie ze składowymi) do tabeli faktów.

    Args:
        fact: Tabela faktów (ziarno: planeta).
        dim_star: Wymiar gwiazd - klucz ``key_col`` musi być unikalny.
        key_col: Klucz relacji fakt -> wymiar gwiazd.
        teff_col: Kolumna z temperaturą efektywną gwiazdy [K] w ``dim_star``.
        hz_col: Flaga ekosfery (0/1) w ``fact``.
        esi_col: Kolumna ESI w zakresie [0, 1] w ``fact``.
        keep_components: Czy zachować kolumny składowe.
        prefix: Prefiks kolumn wynikowych. Domyślny 'Earth20_' odróżnia ważony
            komponent 'Earth20_EsiScore' (0-30) od surowego wsadu 'esi_score'
            (0-1) i grupuje wszystkie cztery kolumny w panelu pól Power BI.

    Returns:
        Kopia ``fact`` wzbogacona o ``{prefix}Score`` (i składowe, jeśli włączone):
        ``Earth20_TempScore`` (0-40), ``Earth20_HabScore`` (0-30),
        ``Earth20_EsiScore`` (0-30), ``Earth20_Score`` (0-100).

    Raises:
        KeyError: Gdy brakuje wymaganych kolumn.
        ValueError: Gdy klucz wymiaru nie jest unikalny, gdy typy kluczy
            są niezgodne, lub gdy join nie dopasował żadnego wiersza.
    """
    _require_columns(fact, {"klucz": key_col, "ekosfera": hz_col, "esi": esi_col}, "fact")
    _require_columns(dim_star, {"klucz": key_col, "temperatura": teff_col}, "dim_star")

    if dim_star[key_col].duplicated().any():
        raise ValueError(f"dim_star ma zduplikowane '{key_col}' - merge rozdmuchałby fakty.")

    # PUŁAPKA: Power Query potrafi wyeksportować ten sam klucz raz jako liczbę,
    # raz jako tekst. Merge wtedy NIE rzuca błędu, tylko nie dopasowuje niczego -
    # i cichaczem zwraca TempScore = 0 dla wszystkich wierszy. Sprawdzamy jawnie.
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
        # Ostrzeżenie, nie błąd: pojedyncze braki są dopuszczalne i dadzą TempScore = 0.
        print(f"UWAGA: {len(out) - matched} z {len(out)} wierszy bez dopasowania w dim_star.")

    teff = out[teff_col].to_numpy(dtype="float64")

    # TempScore: MAX(0, 1 - ABS(StarTemp - 5778) / 5778) * 40
    temp_score = np.clip(1.0 - np.abs(teff - SUN_TEFF_K) / SUN_TEFF_K, 0.0, None) * W_TEMP
    temp_score = np.nan_to_num(temp_score, nan=0.0)

    # HabScore: IF([IsInHabitableZone] = 1, 30, 0)
    hab_score = np.where(out[hz_col].to_numpy() == 1, W_HAB, 0.0)

    # EsiScore: COALESCE(ESI, 0) * 30
    esi_score = out[esi_col].fillna(0.0).to_numpy(dtype="float64") * W_ESI

    out[f"{prefix}Score"] = np.round(temp_score + hab_score + esi_score, 2)

    if keep_components:
        out[f"{prefix}TempScore"] = np.round(temp_score, 2)
        out[f"{prefix}HabScore"] = hab_score
        out[f"{prefix}EsiScore"] = np.round(esi_score, 2)

    return out.drop(columns=[teff_col])


def main() -> None:
    """Wczytuje CSV, liczy score i zapisuje wynik."""
    base = Path(__file__).resolve().parent.parent / "data"
    fact = pd.read_csv(base / "fact_exoplanet_metrics.csv")
    dim_star = pd.read_csv(base / "dim_star.csv")

    result = compute_earth20_score(fact, dim_star)
    result.to_csv(base / "fact_exoplanet_metrics_scored.csv", index=False)
    print(result["Earth20_Score"].describe())
    print(result.filter(like="Earth20_").head())


if __name__ == "__main__":
    main()
