-- Transform rail (metro, tram and train) and ferry infrastructure links into the Digiroad schema.
--
-- The links are loaded by `rail_infraLinks_<date>.sql` and
-- `ferry_infraLinks_<date>.sql` into the staging table
-- `infrastructure_network.infrastructure_link` as EPSG:4326 geography. Here they
-- are projected to EPSG:3067 (the coordinate system used by Digiroad) and given
-- integer IDs so that they can be consumed by the routing schema alongside
-- Digiroad links.
--
-- These links are intentionally kept separate from the Digiroad `dr_linkki`
-- table so that the GeoPackage fixup layer (which applies to Digiroad bus links
-- only) does not affect them.

DROP TABLE IF EXISTS :schema.mml_infra_linkki;

CREATE TABLE :schema.mml_infra_linkki AS
SELECT
    -- MML feature IDs (mtk_id) are unique across these feature types but may overlap with
    -- Digiroad-originated IDs (< 1_000_000_000) and HSL fixup IDs (>= 1_000_000_000).
    -- Adding 10_000_000_000 keeps HSL link IDs apart from both.
    10000000000 + src.external_link_id::bigint AS id,
    src.external_link_id::text AS link_id,
    CASE
        WHEN src.external_link_source = 'temp_hsl_tram' THEN 'hsl_tram'
        ELSE src.external_link_source
    END AS hsl_infra_source,
    CASE
        WHEN src.direction = 'bidirectional' THEN 2
        WHEN src.direction = 'backward' THEN 3
        WHEN src.direction = 'forward' THEN 4
    END AS ajosuunta,
    ST_Transform(src.shape::geometry, 3067) AS geom
FROM infrastructure_network.infrastructure_link src
WHERE src.external_link_source IN ('temp_hsl_tram', 'hsl_tram', 'mml_metro', 'mml_train', 'mml_ferry');

-- Add data integrity constraints.
ALTER TABLE :schema.mml_infra_linkki
    ALTER COLUMN id SET NOT NULL,
    ALTER COLUMN link_id SET NOT NULL,
    ALTER COLUMN hsl_infra_source SET NOT NULL,
    ALTER COLUMN ajosuunta SET NOT NULL,
    ALTER COLUMN geom SET NOT NULL,

    ADD CONSTRAINT mml_infra_linkki_pkey PRIMARY KEY (id),
    ADD CONSTRAINT uk_mml_infra_linkki_link_id UNIQUE (link_id);

CREATE INDEX mml_infra_linkki_geom_idx ON :schema.mml_infra_linkki USING gist (geom);
