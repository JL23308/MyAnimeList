"""Import des données dans PostgreSQL."""
import os
import sys
import time
from pathlib import Path

import psycopg

URL = os.environ.get("DATABASE_URL", "postgresql://mal:mal@localhost:5432/mal")
DOSSIER_DB = Path(os.environ.get("MAL_DOSSIER_DB", "db"))
DOSSIER_DONNEES = Path(os.environ.get("MAL_DOSSIER_DONNEES", "data/raw"))

FICHIERS_BRUTS = {
    "brut.catalogue": "catalogue_2026.csv",
    "brut.anime_2020": "anime.csv",
    "brut.avis": "reviews.csv",
    "brut.liens": "liens.csv",
}
FICHIER_NOTES = "rating_complete.csv"


def log(message):
    print(time.strftime("[%H:%M:%S]"), message, flush=True)


def connecter():
    for _ in range(30):
        try:
            return psycopg.connect(URL)
        except psycopg.OperationalError:
            time.sleep(2)
    sys.exit(f"Impossible de se connecter à {URL}")


def executer(conn, fichier):
    debut = time.time()
    conn.execute((DOSSIER_DB / fichier).read_text(encoding="utf-8"))
    conn.commit()
    log(f"{fichier} ({time.time() - debut:.1f} s)")


def copier(conn, table, fichier, colonnes=""):
    debut = time.time()
    with conn.cursor() as cur:
        with cur.copy(f"COPY {table} {colonnes} FROM STDIN (FORMAT csv, HEADER true)") as copy:
            with open(DOSSIER_DONNEES / fichier, "rb") as f:
                while bloc := f.read(8 * 1024 * 1024):
                    copy.write(bloc)
    conn.commit()
    log(f"{fichier} -> {table} ({time.time() - debut:.1f} s)")


def deja_importe(conn):
    if conn.execute("SELECT to_regclass('public.meta_import')").fetchone()[0] is None:
        return False
    return conn.execute("SELECT 1 FROM meta_import WHERE cle = 'import_termine'").fetchone() is not None


def main():
    conn = connecter()
    if deja_importe(conn) and "--force" not in sys.argv:
        log("Base déjà importée (--force pour réimporter).")
        return

    fichiers = [*FICHIERS_BRUTS.values(), FICHIER_NOTES]
    manquants = [f for f in fichiers if not (DOSSIER_DONNEES / f).exists()]
    if manquants:
        sys.exit(f"Fichiers manquants dans {DOSSIER_DONNEES} : {', '.join(manquants)}")

    debut = time.time()
    conn.execute("DROP SCHEMA IF EXISTS brut CASCADE")
    conn.execute("DROP SCHEMA IF EXISTS import CASCADE")
    conn.execute("DROP SCHEMA public CASCADE")
    conn.execute("CREATE SCHEMA public")
    conn.commit()

    for fichier in ["01_schema.sql", "02_fonctions_import.sql", "03_tables_brutes.sql"]:
        executer(conn, fichier)
    for table, fichier in FICHIERS_BRUTS.items():
        copier(conn, table, fichier)
    for fichier in ["transform/10_anime_catalogue_2026.sql", "transform/11_anime_2020.sql",
                    "transform/30_statistiques_2020.sql"]:
        executer(conn, fichier)

    # TRUNCATE et COPY dans la même transaction : PostgreSQL n'écrit pas les notes dans son journal
    conn.execute("TRUNCATE note_mal")
    copier(conn, "note_mal", FICHIER_NOTES, "(user_id, mal_id, note)")

    for fichier in ["transform/40_notes_mal.sql", "transform/50_avis.sql", "transform/60_liens.sql",
                    "90_vues.sql", "99_nettoyage.sql"]:
        executer(conn, fichier)

    conn.autocommit = True
    conn.execute("VACUUM ANALYZE")
    duree = f"{time.time() - debut:.0f} s"
    conn.execute("INSERT INTO meta_import (cle, valeur) VALUES ('import_termine', %s)", (duree,))

    log(f"Import terminé en {duree}")
    for table in ["anime", "genre", "studio", "statistique_visionnage", "utilisateur_mal", "note_mal",
                  "avis", "lien_anime"]:
        nombre = conn.execute(f"SELECT count(*) FROM {table}").fetchone()[0]
        print(f"    {table:<24}{nombre:>12,}")


if __name__ == "__main__":
    main()
