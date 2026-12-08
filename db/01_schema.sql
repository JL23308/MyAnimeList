CREATE TABLE type_anime (
    id_type     smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    libelle     text NOT NULL UNIQUE
);

CREATE TABLE genre (
    id_genre    smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom         text NOT NULL UNIQUE
);

CREATE TABLE studio (
    id_studio   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom         text NOT NULL UNIQUE
);

CREATE TABLE type_relation (
    id_type_relation smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    libelle          text NOT NULL UNIQUE
);

CREATE TABLE methode_calcul (
    id_methode  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code        text NOT NULL UNIQUE,
    description text NOT NULL
);

CREATE TABLE anime (
    mal_id              integer PRIMARY KEY,
    titre               text NOT NULL,
    titre_japonais      text,
    titre_anglais       text,
    url_image           text,
    score_mal           numeric(4,2) CHECK (score_mal BETWEEN 1 AND 10),
    rang_mal            integer CHECK (rang_mal > 0),
    nb_membres_mal      integer CHECK (nb_membres_mal >= 0),
    nb_notants_mal      integer CHECK (nb_notants_mal >= 0),
    nb_episodes         integer CHECK (nb_episodes >= 0),
    date_debut          date,
    date_fin            date,
    statut              text CHECK (statut IN ('Finished Airing', 'Currently Airing', 'Not yet aired')),
    classification      text CHECK (classification IN ('G', 'PG', 'PG-13', 'R', 'R+')),
    duree_episode_sec   integer CHECK (duree_episode_sec > 0),
    synopsis            text,
    id_type             smallint REFERENCES type_anime,
    CONSTRAINT ck_anime_dates CHECK (date_fin IS NULL OR date_debut IS NULL OR date_fin >= date_debut)
);
CREATE INDEX ix_anime_type ON anime (id_type);
CREATE INDEX ix_anime_date_debut ON anime (date_debut);

CREATE TABLE anime_genre (
    mal_id      integer  NOT NULL REFERENCES anime ON DELETE CASCADE,
    id_genre    smallint NOT NULL REFERENCES genre,
    PRIMARY KEY (mal_id, id_genre)
);
CREATE INDEX ix_anime_genre_genre ON anime_genre (id_genre, mal_id);

CREATE TABLE anime_studio (
    mal_id      integer NOT NULL REFERENCES anime ON DELETE CASCADE,
    id_studio   integer NOT NULL REFERENCES studio,
    PRIMARY KEY (mal_id, id_studio)
);
CREATE INDEX ix_anime_studio_studio ON anime_studio (id_studio, mal_id);

CREATE TABLE statistique_visionnage (
    mal_id          integer PRIMARY KEY REFERENCES anime ON DELETE CASCADE,
    nb_en_cours     integer NOT NULL CHECK (nb_en_cours  >= 0),
    nb_termine      integer NOT NULL CHECK (nb_termine   >= 0),
    nb_en_pause     integer NOT NULL CHECK (nb_en_pause  >= 0),
    nb_abandonne    integer NOT NULL CHECK (nb_abandonne >= 0),
    nb_prevu        integer NOT NULL CHECK (nb_prevu     >= 0),
    nb_membres      integer CHECK (nb_membres >= 0),
    nb_favoris      integer CHECK (nb_favoris >= 0),
    popularite      integer CHECK (popularite >= 0),
    date_releve     date NOT NULL DEFAULT DATE '2020-03-20'
);

CREATE TABLE repartition_note (
    mal_id          integer  NOT NULL REFERENCES anime ON DELETE CASCADE,
    note            smallint NOT NULL CHECK (note BETWEEN 1 AND 10),
    nb_utilisateurs integer  NOT NULL CHECK (nb_utilisateurs >= 0),
    PRIMARY KEY (mal_id, note)
);

CREATE TABLE lien_anime (
    mal_id_source    integer  NOT NULL REFERENCES anime ON DELETE CASCADE,
    mal_id_cible     integer  NOT NULL REFERENCES anime ON DELETE CASCADE,
    id_type_relation smallint NOT NULL REFERENCES type_relation,
    PRIMARY KEY (mal_id_source, mal_id_cible, id_type_relation),
    CONSTRAINT ck_lien_pas_reflexif CHECK (mal_id_source <> mal_id_cible)
);
CREATE INDEX ix_lien_cible ON lien_anime (mal_id_cible);

CREATE TABLE utilisateur_mal (
    user_id     integer PRIMARY KEY
);

CREATE TABLE note_mal (
    user_id     integer  NOT NULL,
    mal_id      integer  NOT NULL,
    note        smallint NOT NULL CHECK (note BETWEEN 1 AND 10)
);

CREATE TABLE avis (
    review_id        integer PRIMARY KEY,
    mal_id           integer NOT NULL REFERENCES anime ON DELETE CASCADE,
    texte            text    NOT NULL,
    note             smallint CHECK (note BETWEEN 1 AND 10),
    nb_episodes_vus  integer  CHECK (nb_episodes_vus >= 0),
    date_publication timestamp,
    verdict          text CHECK (verdict IN ('Recommended', 'Mixed Feelings', 'Not Recommended')),
    nb_nice          integer NOT NULL DEFAULT 0 CHECK (nb_nice          >= 0),
    nb_love_it       integer NOT NULL DEFAULT 0 CHECK (nb_love_it       >= 0),
    nb_funny         integer NOT NULL DEFAULT 0 CHECK (nb_funny         >= 0),
    nb_confusing     integer NOT NULL DEFAULT 0 CHECK (nb_confusing     >= 0),
    nb_informative   integer NOT NULL DEFAULT 0 CHECK (nb_informative   >= 0),
    nb_well_written  integer NOT NULL DEFAULT 0 CHECK (nb_well_written  >= 0),
    nb_creative      integer NOT NULL DEFAULT 0 CHECK (nb_creative      >= 0)
);
CREATE INDEX ix_avis_anime ON avis (mal_id);

CREATE TABLE compte (
    id_compte           integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pseudo              text NOT NULL UNIQUE,
    email               text NOT NULL UNIQUE,
    mot_de_passe_hash   text NOT NULL,
    date_inscription    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE compte_genre_prefere (
    id_compte   integer  NOT NULL REFERENCES compte ON DELETE CASCADE,
    id_genre    smallint NOT NULL REFERENCES genre,
    PRIMARY KEY (id_compte, id_genre)
);

CREATE TABLE like_anime (
    id_compte   integer NOT NULL REFERENCES compte ON DELETE CASCADE,
    mal_id      integer NOT NULL REFERENCES anime  ON DELETE CASCADE,
    date_like   timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (id_compte, mal_id)
);

CREATE TABLE note_compte (
    id_compte   integer  NOT NULL REFERENCES compte ON DELETE CASCADE,
    mal_id      integer  NOT NULL REFERENCES anime  ON DELETE CASCADE,
    note        smallint NOT NULL CHECK (note BETWEEN 1 AND 10),
    date_note   timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (id_compte, mal_id)
);

CREATE TABLE like_avis (
    id_compte   integer NOT NULL REFERENCES compte ON DELETE CASCADE,
    review_id   integer NOT NULL REFERENCES avis   ON DELETE CASCADE,
    date_like   timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (id_compte, review_id)
);

CREATE TABLE similarite_anime (
    id_methode          smallint NOT NULL REFERENCES methode_calcul,
    mal_id_a            integer  NOT NULL REFERENCES anime ON DELETE CASCADE,
    mal_id_b            integer  NOT NULL REFERENCES anime ON DELETE CASCADE,
    score               double precision NOT NULL,
    nb_notes_communes   integer NOT NULL CHECK (nb_notes_communes >= 0),
    date_calcul         timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (id_methode, mal_id_a, mal_id_b),
    CONSTRAINT ck_simil_pas_reflexif CHECK (mal_id_a <> mal_id_b)
);

CREATE TABLE recommandation (
    id_recommandation   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_compte           integer  NOT NULL REFERENCES compte ON DELETE CASCADE,
    mal_id              integer  NOT NULL REFERENCES anime  ON DELETE CASCADE,
    id_methode          smallint NOT NULL REFERENCES methode_calcul,
    score               double precision NOT NULL,
    rang                integer NOT NULL CHECK (rang > 0),
    date_calcul         timestamptz NOT NULL DEFAULT now(),
    UNIQUE (id_compte, id_methode, date_calcul, rang)
);
CREATE INDEX ix_reco_compte ON recommandation (id_compte, id_methode, date_calcul DESC);

CREATE TABLE mesure_performance (
    id_mesure           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    traitement          text NOT NULL,
    version             text NOT NULL,
    implementation      text NOT NULL,
    taille_echantillon  integer NOT NULL CHECK (taille_echantillon > 0),
    nb_notes            bigint  NOT NULL CHECK (nb_notes >= 0),
    repetition          smallint NOT NULL DEFAULT 1,
    temps_ms            numeric(14,3) NOT NULL CHECK (temps_ms >= 0),
    date_mesure         timestamptz NOT NULL DEFAULT now(),
    commentaire         text
);

CREATE TABLE meta_import (
    cle         text PRIMARY KEY,
    valeur      text NOT NULL,
    maj         timestamptz NOT NULL DEFAULT now()
);

INSERT INTO methode_calcul (code, description) VALUES
    ('cosinus_ajuste', 'Similarité item-item : cosinus sur les notes centrées par la moyenne de chaque utilisateur'),
    ('contenu_genres_studios', 'Similarité de contenu : Jaccard pondéré sur genres et studios'),
    ('popularite', 'Animes les plus populaires et les mieux notés (démarrage à froid)');
