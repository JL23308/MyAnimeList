CREATE TEMP TABLE liens_types AS
SELECT DISTINCT
       s.mal_id AS source,
       c.mal_id AS cible,
       CASE
           WHEN tc.libelle = 'Movie' THEN 'Film'
           WHEN tc.libelle IN ('OVA', 'Special', 'TV Special', 'Music', 'CM', 'PV') THEN 'Spécial / OVA'
           WHEN c.date_debut > s.date_debut THEN 'Suite (déduite)'
           WHEN c.date_debut < s.date_debut THEN 'Préquelle (déduite)'
           ELSE 'Lié'
       END AS type_relation
FROM brut.liens l
JOIN anime s ON s.mal_id = import.entier(l.mal_id_source)
JOIN anime c ON c.mal_id = import.entier(l.mal_id_cible)
LEFT JOIN type_anime tc ON tc.id_type = c.id_type
WHERE s.mal_id <> c.mal_id;

INSERT INTO type_relation (libelle)
SELECT DISTINCT type_relation FROM liens_types
ON CONFLICT (libelle) DO NOTHING;

INSERT INTO lien_anime (mal_id_source, mal_id_cible, id_type_relation)
SELECT l.source, l.cible, t.id_type_relation
FROM liens_types l
JOIN type_relation t ON t.libelle = l.type_relation
ON CONFLICT DO NOTHING;

DROP TABLE liens_types;
