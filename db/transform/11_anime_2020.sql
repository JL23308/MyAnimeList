INSERT INTO type_anime (libelle)
SELECT DISTINCT import.type_anime(type) FROM brut.anime_2020
WHERE import.type_anime(type) IS NOT NULL
ON CONFLICT (libelle) DO NOTHING;

CREATE TEMP TABLE anime_2020_nouveaux AS
SELECT b.*
FROM brut.anime_2020 b
WHERE import.entier(b.mal_id) IS NOT NULL
  AND NOT import.est_adulte(b.rating, b.genres)
  AND NOT EXISTS (SELECT 1 FROM anime a WHERE a.mal_id = import.entier(b.mal_id))
  AND NOT EXISTS (SELECT 1 FROM import.anime_exclu e WHERE e.mal_id = import.entier(b.mal_id));

INSERT INTO anime (mal_id, titre, titre_japonais, titre_anglais, score_mal, rang_mal,
                   nb_membres_mal, nb_episodes, date_debut, date_fin, classification,
                   duree_episode_sec, id_type)
SELECT DISTINCT ON (import.entier(b.mal_id))
       import.entier(b.mal_id),
       coalesce(import.vide(b.name), '(sans titre)'),
       import.vide(b.japanese_name),
       import.vide(b.english_name),
       CASE WHEN import.decimal(b.score) BETWEEN 1 AND 10 THEN import.decimal(b.score) END,
       NULLIF(import.entier(b.ranked), 0),
       import.entier(b.members),
       import.entier(b.episodes),
       import.debut_diffusion(b.aired),
       import.fin_coherente(import.debut_diffusion(b.aired), import.fin_diffusion(b.aired)),
       import.classification(b.rating),
       import.duree_sec(b.duration),
       t.id_type
FROM anime_2020_nouveaux b
LEFT JOIN type_anime t ON t.libelle = import.type_anime(b.type)
ORDER BY import.entier(b.mal_id)
ON CONFLICT (mal_id) DO NOTHING;

INSERT INTO genre (nom)
SELECT DISTINCT g FROM anime_2020_nouveaux b, LATERAL import.liste(b.genres) g
ON CONFLICT (nom) DO NOTHING;

INSERT INTO anime_genre (mal_id, id_genre)
SELECT DISTINCT import.entier(b.mal_id), ge.id_genre
FROM anime_2020_nouveaux b, LATERAL import.liste(b.genres) g
JOIN genre ge ON ge.nom = g
ON CONFLICT DO NOTHING;

INSERT INTO studio (nom)
SELECT DISTINCT s FROM anime_2020_nouveaux b, LATERAL import.liste(b.studios) s
ON CONFLICT (nom) DO NOTHING;

INSERT INTO anime_studio (mal_id, id_studio)
SELECT DISTINCT import.entier(b.mal_id), st.id_studio
FROM anime_2020_nouveaux b, LATERAL import.liste(b.studios) s
JOIN studio st ON st.nom = s
ON CONFLICT DO NOTHING;

DROP TABLE anime_2020_nouveaux;
