INSERT INTO avis (review_id, mal_id, texte, note, nb_episodes_vus, date_publication, verdict,
                  nb_nice, nb_love_it, nb_funny, nb_confusing, nb_informative, nb_well_written, nb_creative)
SELECT DISTINCT ON (import.entier(v.review_id))
       import.entier(v.review_id),
       a.mal_id,
       v.review,
       CASE WHEN import.entier(v.overall_rating) BETWEEN 1 AND 10 THEN import.entier(v.overall_rating) END,
       CASE WHEN import.entier(v.episodes_seen) >= 0 THEN import.entier(v.episodes_seen) END,
       import.date_mal(v.post_time)::timestamp,
       CASE WHEN v.recommendation_status IN ('Recommended', 'Mixed Feelings', 'Not Recommended')
            THEN v.recommendation_status END,
       coalesce(import.entier(v.nice), 0),
       coalesce(import.entier(v.love_it), 0),
       coalesce(import.entier(v.funny), 0),
       coalesce(import.entier(v.confusing), 0),
       coalesce(import.entier(v.informative), 0),
       coalesce(import.entier(v.well_written), 0),
       coalesce(import.entier(v.creative), 0)
FROM brut.avis v
JOIN anime a ON a.mal_id = import.entier(v.work_id)
WHERE import.entier(v.review_id) IS NOT NULL
  AND import.vide(v.review) IS NOT NULL
ORDER BY import.entier(v.review_id)
ON CONFLICT (review_id) DO NOTHING;
