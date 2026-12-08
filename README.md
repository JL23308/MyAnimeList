# MyAnimeList : recommandation d'animes

Projet tutoré 3A FISA INFO, Polytech Lyon, 2026-2027.

## Prérequis

- Docker Desktop
- 15 Go d'espace disque libre
- Un compte Kaggle, pour télécharger 2 des 5 fichiers de données (voir [data/README.md](data/README.md))

Versions utilisées : PostgreSQL 19 et Python 3.15.

## Lancer le projet

```bash
cp .env.example .env
docker compose up -d
```

Au premier lancement, le conteneur `outils` télécharge les données manquantes dans `data/raw`, puis les importe
dans la base (une dizaine de minutes). Aux lancements suivants, la base est déjà remplie et rien n'est refait.

Pour suivre l'import : `docker compose logs -f outils`

Connexion à la base (DBeaver, psql…) : `localhost:5432`, base `mal`, utilisateur `mal`, mot de passe `mal`.

| Action | Commande |
|---|---|
| Réimporter toutes les données | `docker compose run --rm outils python importer.py --force` |
| Ouvrir psql | `docker compose exec db psql -U mal` |
| Supprimer la base | `docker compose down -v` |

## Organisation

```
docker-compose.yml          base PostgreSQL + conteneur outils
data/raw/                   fichiers sources (non versionnés)
db/
  01_schema.sql             tables, contraintes, index
  02_fonctions_import.sql   fonctions de nettoyage des données
  03_tables_brutes.sql      tables temporaires qui reçoivent les CSV
  transform/                conversion des tables brutes vers les tables finales
  90_vues.sql               vues
  99_nettoyage.sql          suppression des tables temporaires
outils/
  telecharger.py            téléchargement des sources
  importer.py               import dans la base
docs/                       cahier des charges, diagramme de classes
```

## Fonctionnement de l'import

1. `importer.py` vérifie si la base est déjà importée (table `meta_import`). Si oui, il s'arrête.
2. Il crée les tables (`01_schema.sql`) et les fonctions de nettoyage (`02_fonctions_import.sql`).
3. Les CSV sont copiés tels quels dans des tables temporaires du schéma `brut`, toutes les colonnes en texte
   (`COPY`).
4. Les scripts de `db/transform` convertissent ces données vers les vraies tables : valeurs `Unknown` en NULL,
   dates `Apr 3, 1998` en dates, durées `24 min. per ep.` en secondes, exclusion des contenus pour adultes…
5. Les 57,6 millions de notes sont copiées directement dans `note_mal`. La clé primaire et les index sont créés
   après le chargement, ce qui est beaucoup plus rapide.
6. Les vues sont créées, les tables temporaires supprimées, et la ligne `import_termine` est ajoutée dans
   `meta_import`.

Pour vérifier que l'import est allé au bout :

```sql
SELECT * FROM meta_import;
```
