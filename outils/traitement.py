"""Traitement mesuré : classement des animes les mieux notés, en Python et en SQL."""
import os
import statistics
import sys
import time

import psycopg

URL = os.environ.get("DATABASE_URL", "postgresql://mal:mal@localhost:5432/mal")
TAILLES = [1_000_000, 2_000_000, 4_000_000, 8_000_000, 16_000_000]
REPETITIONS = 3
MIN_NOTES = 50
TOP = 10


def classement_python(conn, nb_notes):
    somme = {}
    nombre = {}
    with conn.cursor(name="notes") as cur:
        cur.itersize = 100_000
        cur.execute("SELECT mal_id, note FROM note_mal ORDER BY user_id, mal_id LIMIT %s", (nb_notes,))
        for mal_id, note in cur:
            somme[mal_id] = somme.get(mal_id, 0) + note
            nombre[mal_id] = nombre.get(mal_id, 0) + 1
    conn.commit()

    moyennes = [(somme[a] / nombre[a], a) for a in somme if nombre[a] >= MIN_NOTES]
    moyennes.sort(reverse=True)
    return [a for _, a in moyennes[:TOP]]


def classement_sql(conn, nb_notes):
    lignes = conn.execute("""
        SELECT mal_id
        FROM (SELECT mal_id, note FROM note_mal ORDER BY user_id, mal_id LIMIT %s) n
        GROUP BY mal_id
        HAVING count(*) >= %s
        ORDER BY avg(note) DESC, mal_id DESC
        LIMIT %s""", (nb_notes, MIN_NOTES, TOP)).fetchall()
    conn.commit()
    return [a for (a,) in lignes]


def mesurer(conn, fonction, nb_notes):
    temps = []
    for _ in range(REPETITIONS):
        debut = time.perf_counter()
        resultat = fonction(conn, nb_notes)
        temps.append(time.perf_counter() - debut)
    return statistics.median(temps), resultat


def main():
    conn = psycopg.connect(URL)
    total = conn.execute("SELECT count(*) FROM note_mal").fetchone()[0]
    tailles = [t for t in TAILLES if t <= total]

    print(f"{'notes':>12} {'Python (s)':>11} {'x2':>6} {'SQL (s)':>9} {'x2':>6}")
    precedent = None
    for nb_notes in tailles:
        t_python, top_python = mesurer(conn, classement_python, nb_notes)
        t_sql, top_sql = mesurer(conn, classement_sql, nb_notes)
        if top_python != top_sql:
            sys.exit(f"Résultats différents pour {nb_notes} notes")

        for version, t in [("python", t_python), ("sql", t_sql)]:
            conn.execute("""
                INSERT INTO mesure_performance (traitement, version, implementation, taille_echantillon,
                                                nb_notes, repetition, temps_ms)
                VALUES ('classement_mieux_notes', 'mediane', %s, %s, %s, %s, %s)""",
                         (version, nb_notes, nb_notes, REPETITIONS, round(t * 1000, 3)))
        conn.commit()

        ratio_python = f"{t_python / precedent[0]:.2f}" if precedent else ""
        ratio_sql = f"{t_sql / precedent[1]:.2f}" if precedent else ""
        print(f"{nb_notes:>12,} {t_python:>11.2f} {ratio_python:>6} {t_sql:>9.2f} {ratio_sql:>6}", flush=True)
        precedent = (t_python, t_sql)


if __name__ == "__main__":
    main()
