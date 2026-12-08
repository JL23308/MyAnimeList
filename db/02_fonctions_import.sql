CREATE SCHEMA IF NOT EXISTS import;

CREATE OR REPLACE FUNCTION import.vide(t text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN btrim(t) IN ('', 'Unknown', 'unknown', 'None', 'none', 'N/A', 'NaN', 'nan',
                                  'Not available', '?', 'null', 'NULL')
                THEN NULL ELSE btrim(t) END
$$;

CREATE OR REPLACE FUNCTION import.entier(t text) RETURNS integer
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN replace(import.vide(t), ',', '') ~ '^-?[0-9]+(\.[0-9]+)?$'
                THEN round(replace(import.vide(t), ',', '')::numeric)::integer END
$$;

CREATE OR REPLACE FUNCTION import.decimal(t text) RETURNS numeric
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN import.vide(t) ~ '^-?[0-9]+(\.[0-9]+)?$' THEN import.vide(t)::numeric END
$$;

CREATE OR REPLACE FUNCTION import.date_mal(t text) RETURNS date
LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE AS $$
DECLARE
    s text := import.vide(t);
BEGIN
    IF s IS NULL THEN RETURN NULL; END IF;
    IF s ~ '^\d{4}-\d{2}-\d{2}' THEN RETURN left(s, 10)::date; END IF;
    IF s ~ '^\d{4}-\d{2}$' THEN RETURN (s || '-01')::date; END IF;
    IF s ~ '^[A-Za-z]{3}\s+\d{1,2},\s*\d{4}\s' THEN s := substring(s FROM '^[A-Za-z]{3}\s+\d{1,2},\s*\d{4}'); END IF;
    IF s ~ '^[A-Za-z]{3}\s+\d{1,2},\s*\d{4}$' THEN RETURN to_date(s, 'Mon DD, YYYY'); END IF;
    IF s ~ '^[A-Za-z]{3},?\s+\d{4}$' THEN RETURN to_date(replace(s, ',', ''), 'Mon YYYY'); END IF;
    IF s ~ '^\d{4}$' THEN RETURN make_date(s::int, 1, 1); END IF;
    RETURN NULL;
EXCEPTION WHEN others THEN
    RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION import.debut_diffusion(t text) RETURNS date
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$ SELECT import.date_mal(split_part(t, ' to ', 1)) $$;

CREATE OR REPLACE FUNCTION import.fin_diffusion(t text) RETURNS date
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN position(' to ' IN t) > 0 THEN import.date_mal(split_part(t, ' to ', 2))
                ELSE import.date_mal(t) END
$$;

CREATE OR REPLACE FUNCTION import.duree_sec(t text) RETURNS integer
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN import.vide(t) ~ '^\d+(\.\d+)?$' THEN NULLIF(round(import.vide(t)::numeric)::integer, 0)
    ELSE NULLIF(
             coalesce((substring(t FROM '(\d+)\s*hr'))::int * 3600, 0)
           + coalesce((substring(t FROM '(\d+)\s*min'))::int * 60, 0)
           + coalesce((substring(t FROM '(\d+)\s*sec'))::int, 0), 0) END
$$;

CREATE OR REPLACE FUNCTION import.classification(t text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN c = 'RX' THEN 'Rx'
                WHEN c IN ('G', 'PG', 'PG-13', 'R', 'R+') THEN c END
    FROM (SELECT upper(replace(split_part(import.vide(t), ' ', 1), '_', '-')) AS c) x
$$;

CREATE OR REPLACE FUNCTION import.type_anime(t text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE lower(replace(import.vide(t), '_', ' '))
                WHEN 'tv' THEN 'TV' WHEN 'movie' THEN 'Movie' WHEN 'ova' THEN 'OVA' WHEN 'ona' THEN 'ONA'
                WHEN 'special' THEN 'Special' WHEN 'tv special' THEN 'TV Special' WHEN 'music' THEN 'Music'
                WHEN 'cm' THEN 'CM' WHEN 'pv' THEN 'PV' WHEN 'unknown' THEN NULL
                ELSE import.vide(t) END
$$;

CREATE OR REPLACE FUNCTION import.statut(t text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE lower(replace(import.vide(t), '_', ' '))
                WHEN 'finished airing'  THEN 'Finished Airing'  WHEN 'finished' THEN 'Finished Airing'
                WHEN 'currently airing' THEN 'Currently Airing' WHEN 'airing'   THEN 'Currently Airing'
                WHEN 'not yet aired'    THEN 'Not yet aired'    WHEN 'upcoming' THEN 'Not yet aired' END
$$;

CREATE OR REPLACE FUNCTION import.liste(t text) RETURNS SETOF text
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT DISTINCT btrim(e)
    FROM unnest(string_to_array(regexp_replace(coalesce(import.vide(t), ''), '[\[\]''"]', '', 'g'), ',')) AS e
    WHERE import.vide(e) IS NOT NULL
$$;

CREATE OR REPLACE FUNCTION import.est_adulte(classif text, genres text) RETURNS boolean
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT coalesce(import.classification(classif) = 'Rx', false)
        OR coalesce(genres ILIKE '%Hentai%', false)
$$;

CREATE OR REPLACE FUNCTION import.fin_coherente(debut date, fin date) RETURNS date
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN fin < debut THEN NULL ELSE fin END
$$;

CREATE TABLE IF NOT EXISTS import.anime_exclu (mal_id integer PRIMARY KEY);
