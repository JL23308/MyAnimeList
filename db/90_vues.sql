CREATE OR REPLACE VIEW v_anime_fiche AS
SELECT a.mal_id, a.titre, a.titre_anglais, a.titre_japonais, t.libelle AS type,
       a.nb_episodes, a.date_debut, a.date_fin, a.statut, a.classification,
       a.score_mal, a.rang_mal, a.nb_membres_mal, a.url_image, a.synopsis,
       (SELECT array_agg(g.nom ORDER BY g.nom) FROM anime_genre ag JOIN genre g USING (id_genre)
         WHERE ag.mal_id = a.mal_id) AS genres,
       (SELECT array_agg(s.nom ORDER BY s.nom) FROM anime_studio ast JOIN studio s USING (id_studio)
         WHERE ast.mal_id = a.mal_id) AS studios
FROM anime a
LEFT JOIN type_anime t USING (id_type);

CREATE MATERIALIZED VIEW mv_stat_anime AS
SELECT mal_id,
       count(*)                         AS nb_notes,
       round(avg(note), 3)              AS moyenne,
       round(stddev_samp(note), 3)      AS ecart_type
FROM note_mal
GROUP BY mal_id;
CREATE UNIQUE INDEX ux_mv_stat_anime ON mv_stat_anime (mal_id);

CREATE MATERIALIZED VIEW mv_stat_utilisateur AS
SELECT user_id,
       count(*)                         AS nb_notes,
       round(avg(note), 3)              AS moyenne,
       round(stddev_samp(note), 3)      AS ecart_type
FROM note_mal
GROUP BY user_id;
CREATE UNIQUE INDEX ux_mv_stat_utilisateur ON mv_stat_utilisateur (user_id);
