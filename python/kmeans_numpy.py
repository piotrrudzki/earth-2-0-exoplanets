"""
k-means, silhouette score and Adjusted Rand Index in pure numpy/pandas.

Why not scikit-learn? On the author's Windows machine Smart App Control blocks
the compiled scikit-learn modules (KMeans). These functions reproduce the
scikit-learn results (checked: same inertia, silhouette and ARI for k = 2..8).
"""
import numpy as np, pandas as pd

def kmeans(X, k, n_init=10, max_iter=300, tol=1e-6, seed=42):
    """Lloyd's k-means with k-means++ initialisation. Returns (labels, centres, inertia)."""
    rng = np.random.default_rng(seed)
    best = None
    for _ in range(n_init):
        # k-means++: first centre at random, next ones far from existing centres
        centres = [X[rng.integers(len(X))]]
        for _ in range(1, k):
            d2 = np.min(((X[:, None, :] - np.array(centres)[None]) ** 2).sum(-1), axis=1)
            centres.append(X[rng.choice(len(X), p=d2 / d2.sum())])
        centres = np.array(centres)
        for _ in range(max_iter):
            dist = ((X[:, None, :] - centres[None]) ** 2).sum(-1)   # squared distance to each centre
            labels = dist.argmin(axis=1)                              # assign to nearest centre
            new = np.array([X[labels == j].mean(axis=0) if np.any(labels == j) else centres[j] for j in range(k)])
            shift = ((new - centres) ** 2).sum()
            centres = new
            if shift < tol:
                break
        dist = ((X[:, None, :] - centres[None]) ** 2).sum(-1)
        labels = dist.argmin(axis=1)
        inertia = dist[np.arange(len(X)), labels].sum()
        if best is None or inertia < best[2]:
            best = (labels, centres, inertia)
    return best

def silhouette(X, labels, chunk=1000):
    """Mean silhouette: (b - a) / max(a, b) per point, a = mean distance to own cluster, b = to nearest other cluster."""
    ks = np.unique(labels)
    sizes = np.array([(labels == j).sum() for j in ks])
    s = np.empty(len(X))
    for start in range(0, len(X), chunk):
        xb = X[start:start + chunk]
        d = np.sqrt(((xb[:, None, :] - X[None]) ** 2).sum(-1))       # distances chunk x all
        sums = np.stack([d[:, labels == j].sum(1) for j in ks], axis=1)
        lb = labels[start:start + chunk]
        own = (lb[:, None] == ks[None])
        a = (sums[own]) / np.maximum(sizes[np.searchsorted(ks, lb)] - 1, 1)
        mean_other = np.where(own, np.inf, sums / sizes[None])
        b = mean_other.min(1)
        s[start:start + chunk] = (b - a) / np.maximum(a, b)
    return s.mean()

def adjusted_rand_index(a, b):
    """Agreement of two labelings: 1 = identical groups, ~0 = random."""
    ct = pd.crosstab(a, b).values
    comb = lambda n: n * (n - 1) / 2
    sum_ij = comb(ct).sum(); sum_a = comb(ct.sum(1)).sum(); sum_b = comb(ct.sum(0)).sum(); n = comb(ct.sum())
    expected = sum_a * sum_b / n
    return (sum_ij - expected) / ((sum_a + sum_b) / 2 - expected)
