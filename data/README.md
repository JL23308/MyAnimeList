# Données

Les fichiers sont trop gros pour Git : ils sont placés dans `data/raw/`, qui est ignoré par Git.

| Fichier | Source | Contenu |
|---|---|---|
| `rating_complete.csv` | [Hugging Face profoz/anime_rating_complete](https://huggingface.co/datasets/profoz/anime_rating_complete) | 57,6 millions de notes (2020) |
| `catalogue_2026.csv` | [GitHub meesvandongen/anime-dataset](https://github.com/meesvandongen/anime-dataset) | 25 819 animes avec genres, studios et synopsis |
| `liens.csv` | [GitHub manami-project/anime-offline-database](https://github.com/manami-project/anime-offline-database) | 31 237 liens entre animes |
| `anime.csv` | [Kaggle hernan4444](https://www.kaggle.com/datasets/hernan4444/anime-recommendation-database-2020?select=anime.csv) | statistiques de visionnage 2020 |
| `reviews.csv` | [Kaggle natlee](https://www.kaggle.com/datasets/natlee/myanimelist-comment-dataset-v2?select=reviews.csv) | 224 641 avis |

Les trois premiers sont téléchargés automatiquement par `outils/telecharger.py`. Le catalogue et les liens sont
aussi mis en forme au passage : les synopsis sont ajoutés au catalogue, et seuls les identifiants MyAnimeList
sont gardés dans les liens.

Les deux fichiers Kaggle demandent un compte : il faut les télécharger à la main et les mettre dans `data/raw/`.
