DELETE FROM note_mal n
WHERE NOT EXISTS (SELECT 1 FROM anime a WHERE a.mal_id = n.mal_id);

INSERT INTO utilisateur_mal (user_id)
SELECT DISTINCT user_id FROM note_mal;

ALTER TABLE note_mal ADD CONSTRAINT pk_note_mal PRIMARY KEY (user_id, mal_id);
CREATE INDEX ix_note_mal_anime ON note_mal (mal_id, user_id) INCLUDE (note);
ALTER TABLE note_mal
    ADD CONSTRAINT fk_note_mal_utilisateur FOREIGN KEY (user_id) REFERENCES utilisateur_mal,
    ADD CONSTRAINT fk_note_mal_anime FOREIGN KEY (mal_id) REFERENCES anime ON DELETE CASCADE;
