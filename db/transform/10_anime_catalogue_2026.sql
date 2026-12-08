INSERT INTO type_anime (libelle)
SELECT DISTINCT import.type_anime(media_type) FROM brut.catalogue
WHERE import.type_anime(media_type) IS NOT NULL
ON CONFLICT (libelle) DO NOTHING;

INSERT INTO import.anime_exclu (mal_id)
SELECT DISTINCT import.entier(id) FROM brut.catalogue
WHERE import.est_adulte(rating, genres)
ON CONFLICT DO NOTHING;

INSERT INTO anime (mal_id, titre, titre_japonais, titre_anglais, url_image, score_mal, rang_mal,
                   nb_membres_mal, nb_notants_mal, nb_episodes, date_debut, date_fin, statut,
                   classification, duree_episode_sec, synopsis, id_type)
SELECT DISTINCT ON (import.entier(c.id))
       import.entier(c.id),
       import.vide(c.title),
       import.vide(c.title_ja),
       import.vide(c.title_en),
       import.vide(c.image),
       CASE WHEN import.decimal(c.mean) BETWEEN 1 AND 10 THEN import.decimal(c.mean) END,
       NULLIF(import.entier(c.rank), 0),
       import.entier(c.num_list_users),
       import.entier(c.num_scoring_users),
       import.entier(c.num_episodes),
       import.date_mal(c.start_date),
       import.fin_coherente(import.date_mal(c.start_date), import.date_mal(c.end_date)),
       import.statut(c.status),
       import.classification(c.rating),
       import.duree_sec(c.average_episode_duration),
       import.vide(c.synopsis),
       t.id_type
FROM brut.catalogue c
LEFT JOIN type_anime t ON t.libelle = import.type_anime(c.media_type)
WHERE import.entier(c.id) IS NOT NULL
  AND import.vide(c.title) IS NOT NULL
  AND NOT import.est_adulte(c.rating, c.genres)
ORDER BY import.entier(c.id)
ON CONFLICT (mal_id) DO NOTHING;

INSERT INTO genre (nom)
SELECT DISTINCT g
FROM brut.catalogue c
JOIN anime a ON a.mal_id = import.entier(c.id),
     LATERAL import.liste(c.genres) g
ON CONFLICT (nom) DO NOTHING;

INSERT INTO anime_genre (mal_id, id_genre)
SELECT DISTINCT a.mal_id, ge.id_genre
FROM brut.catalogue c
JOIN anime a ON a.mal_id = import.entier(c.id),
     LATERAL import.liste(c.genres) g
JOIN genre ge ON ge.nom = g
ON CONFLICT DO NOTHING;

INSERT INTO studio (nom)
SELECT DISTINCT s
FROM brut.catalogue c
JOIN anime a ON a.mal_id = import.entier(c.id),
     LATERAL import.liste(c.studios) s
ON CONFLICT (nom) DO NOTHING;

INSERT INTO anime_studio (mal_id, id_studio)
SELECT DISTINCT a.mal_id, st.id_studio
FROM brut.catalogue c
JOIN anime a ON a.mal_id = import.entier(c.id),
     LATERAL import.liste(c.studios) s
JOIN studio st ON st.nom = s
ON CONFLICT DO NOTHING;
