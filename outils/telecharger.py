"""Téléchargement des sources dans data/raw."""
import csv
import io
import json
import os
import re
import sys
import urllib.request
import zipfile
from pathlib import Path

DOSSIER = Path(os.environ.get("MAL_DOSSIER_DONNEES", "data/raw"))

URL_NOTES = "https://huggingface.co/datasets/profoz/anime_rating_complete/resolve/main/rating_complete.csv"
URL_CATALOGUE = "https://codeload.github.com/meesvandongen/anime-dataset/zip/refs/heads/main"
URL_LIENS = ("https://github.com/manami-project/anime-offline-database/releases/latest/download/"
             "anime-offline-database-minified.json")
KAGGLE = {
    "anime.csv": "https://www.kaggle.com/datasets/hernan4444/anime-recommendation-database-2020?select=anime.csv",
    "reviews.csv": "https://www.kaggle.com/datasets/natlee/myanimelist-comment-dataset-v2?select=reviews.csv",
}


def telecharger(url, chemin):
    partiel = chemin.with_suffix(".part")
    urllib.request.urlretrieve(url, partiel)
    partiel.replace(chemin)


def notes(chemin):
    telecharger(URL_NOTES, chemin)


def catalogue(chemin):
    # anime-standalone.csv n'a pas les synopsis : ils sont dans un fichier JSON par anime
    archive = chemin.with_suffix(".zip")
    telecharger(URL_CATALOGUE, archive)
    with zipfile.ZipFile(archive) as z:
        synopsis = {}
        for nom in z.namelist():
            m = re.search(r"/data/anime/(\d+)\.json$", nom)
            if m:
                synopsis[m.group(1)] = (json.loads(z.read(nom)).get("synopsis") or "").strip()
        nom_csv = next(n for n in z.namelist() if n.endswith("data/anime-standalone.csv"))
        lignes = list(csv.DictReader(io.TextIOWrapper(z.open(nom_csv), encoding="utf-8")))
    archive.unlink()

    with open(chemin, "w", newline="", encoding="utf-8") as f:
        ecrivain = csv.DictWriter(f, fieldnames=[*lignes[0].keys(), "synopsis"])
        ecrivain.writeheader()
        for ligne in lignes:
            ligne["synopsis"] = synopsis.get(ligne["id"], "")
            ecrivain.writerow(ligne)


def liens(chemin):
    # manami donne des adresses de pages ; on garde les paires d'identifiants MyAnimeList
    fichier_json = chemin.with_suffix(".json")
    telecharger(URL_LIENS, fichier_json)
    animes = json.loads(fichier_json.read_text(encoding="utf-8"))["data"]
    fichier_json.unlink()

    mal = re.compile(r"https://myanimelist\.net/anime/(\d+)")
    paires = set()
    for anime in animes:
        ids = [int(m.group(1)) for url in anime["sources"] if (m := mal.fullmatch(url))]
        lies = [int(m.group(1)) for url in anime.get("relatedAnime", []) if (m := mal.fullmatch(url))]
        paires.update((a, b) for a in ids for b in lies if a != b)

    with open(chemin, "w", newline="", encoding="utf-8") as f:
        ecrivain = csv.writer(f)
        ecrivain.writerow(["mal_id_source", "mal_id_cible"])
        ecrivain.writerows(sorted(paires))


def main():
    DOSSIER.mkdir(parents=True, exist_ok=True)
    for nom, fonction in [("rating_complete.csv", notes), ("catalogue_2026.csv", catalogue), ("liens.csv", liens)]:
        if not (DOSSIER / nom).exists():
            print(f"Téléchargement de {nom}...", flush=True)
            fonction(DOSSIER / nom)

    manquants = [nom for nom in KAGGLE if not (DOSSIER / nom).exists()]
    for nom in manquants:
        print(f"{nom} : à télécharger depuis Kaggle et à mettre dans {DOSSIER} : {KAGGLE[nom]}")
    if manquants:
        sys.exit(1)


if __name__ == "__main__":
    main()
