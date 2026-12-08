INSERT INTO statistique_visionnage (mal_id, nb_en_cours, nb_termine, nb_en_pause, nb_abandonne,
                                    nb_prevu, nb_membres, nb_favoris, popularite)
SELECT DISTINCT ON (a.mal_id)
       a.mal_id,
       coalesce(import.entier(b.watching), 0),
       coalesce(import.entier(b.completed), 0),
       coalesce(import.entier(b.on_hold), 0),
       coalesce(import.entier(b.dropped), 0),
       coalesce(import.entier(b.plan_to_watch), 0),
       import.entier(b.members),
       import.entier(b.favorites),
       import.entier(b.popularity)
FROM brut.anime_2020 b
JOIN anime a ON a.mal_id = import.entier(b.mal_id)
ORDER BY a.mal_id
ON CONFLICT (mal_id) DO NOTHING;

INSERT INTO repartition_note (mal_id, note, nb_utilisateurs)
SELECT a.mal_id, r.note, import.entier(r.nb)
FROM brut.anime_2020 b
JOIN anime a ON a.mal_id = import.entier(b.mal_id)
CROSS JOIN LATERAL (VALUES (1, b.score_1), (2, b.score_2), (3, b.score_3), (4, b.score_4),
                           (5, b.score_5), (6, b.score_6), (7, b.score_7), (8, b.score_8),
                           (9, b.score_9), (10, b.score_10)) AS r(note, nb)
WHERE import.entier(r.nb) IS NOT NULL
ON CONFLICT DO NOTHING;
