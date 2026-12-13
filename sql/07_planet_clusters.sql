/* =====================================================================
   Earth 2.0 - Stage 9: clustering result
   07_planet_clusters.sql
   Table for the k-means result (written by python/planet_clustering.ipynb)
   and the dim_planet view extended with the cluster name.
   Run this script BEFORE the last notebook cell (it creates the table).
   ===================================================================== */
USE Earth20;
GO

IF OBJECT_ID(N'dw.planet_cluster') IS NULL
CREATE TABLE dw.planet_cluster (
    PlanetID     INT          NOT NULL CONSTRAINT PK_planet_cluster PRIMARY KEY
                              CONSTRAINT FK_planet_cluster_planet REFERENCES dw.dim_planet (PlanetID),
    Cluster      VARCHAR(30)  NOT NULL,
    ClusterOrder TINYINT      NOT NULL,
    loaded_at    DATETIME2(0) NOT NULL CONSTRAINT DF_planet_cluster_loaded DEFAULT SYSDATETIME()
);
GO

/* dim_planet view now also returns the k-means cluster.
   Planets with a data quality flag were not clustered -> "Not clustered". */
CREATE OR ALTER VIEW bi.vw_dim_planet AS
SELECT
    p.PlanetID,
    p.pl_name,
    p.PlanetClass,
    PlanetClassOrder = CAST(p.PlanetClassOrder AS INT),
    Cluster          = ISNULL(c.Cluster, 'Not clustered'),
    ClusterOrder     = CAST(ISNULL(c.ClusterOrder, 9) AS INT)
FROM dw.dim_planet AS p
LEFT JOIN dw.planet_cluster AS c ON c.PlanetID = p.PlanetID;
GO
