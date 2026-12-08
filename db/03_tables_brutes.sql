CREATE SCHEMA brut;

CREATE UNLOGGED TABLE brut.catalogue (
    id text, title text, title_ja text, title_en text, image text, mean text, rank text,
    num_list_users text, num_scoring_users text, num_episodes text, start_date text, end_date text,
    media_type text, status text, rating text, average_episode_duration text, genres text, studios text,
    synopsis text
);

CREATE UNLOGGED TABLE brut.anime_2020 (
    mal_id text, name text, score text, genres text, english_name text, japanese_name text, type text,
    episodes text, aired text, premiered text, producers text, licensors text, studios text, source text,
    duration text, rating text, ranked text, popularity text, members text, favorites text, watching text,
    completed text, on_hold text, dropped text, plan_to_watch text,
    score_10 text, score_9 text, score_8 text, score_7 text, score_6 text,
    score_5 text, score_4 text, score_3 text, score_2 text, score_1 text
);

CREATE UNLOGGED TABLE brut.avis (
    id text, work_id text, url text, work_name text, post_time text, episodes_seen text,
    overall_rating text, author text, review_id text, review text, recommendation_status text,
    nice text, love_it text, funny text, confusing text, informative text, well_written text, creative text
);

CREATE UNLOGGED TABLE brut.liens (
    mal_id_source text, mal_id_cible text
);
