# Modèles de documents

English: [../en/templates.md](../en/templates.md)

Ce dépôt contient les modèles [Typst](https://typst.app) des documents PDF produits par
`mairie360-api` (épopée MAIR-1263). Le premier est l'attestation de formation du module
E-learning. Un modèle change l'apparence d'un document sans version de l'API : il est publié dans
un bucket que l'API lit.

## Organisation

```
templates/<document>/
  template.typ    # la mise en page
  schema.json     # schéma JSON des données envoyées par l'API
  example.json    # données d'exemple, valides selon schema.json
fonts/            # polices communes à tous les modèles (seules celles-ci sont utilisées)
assets/           # images et fichiers Typst partagés (#import "/assets/x.typ": *)
```

`<document>` est le nom demandé par l'API (`attestation`) : minuscules, chiffres et `-`.

## Écrire un modèle

- Les données arrivent en une chaîne JSON : commencer par
  `#let data = json(bytes(sys.inputs.at("data")))`.
- Afficher les valeurs comme du texte (`#entry.first_name`, `[#entry.course_title]`) : une
  valeur n'est jamais évaluée comme du code Typst, un agent nommé `#exit()` est imprimé tel quel.
- Les chemins partent de la racine du dépôt (`/assets/logo.svg`, `/fonts/...`). Un modèle ne
  lit rien hors de ce dépôt, ne télécharge pas de paquet (`@preview/...`) et n'a pas `today()` :
  l'API envoie toutes les dates utiles, déjà formatées.
- N'utiliser que les polices de `fonts/` (ajouter la licence à côté d'une nouvelle police).
- Garder `schema.json` strict (`additionalProperties: false`, `required`, bornes) : l'API y
  vérifie ses données avant chaque rendu et répond une erreur serveur si elles ne collent pas.
- `example.json` doit être valide et montrer les cas longs (noms longs, valeurs optionnelles
  absentes, plusieurs pages).

L'API rend aussi ses propres données d'exemple (son contrat) avec chaque nouveau modèle : un
schéma qui refuse ce que l'API envoie, ou un modèle qui ne compile pas avec, est refusé.

## Aperçu en local

Avec docker et l'accès en lecture aux images de l'API :

```bash
scripts/preview.sh                 # mairie360-api:dev
API_TAG=staging scripts/preview.sh
```

Le script lance `mairie360-api document-check` depuis l'image de l'API, les mêmes vérifications que la CI et que
l'API, et écrit dans `previews/` deux PDF par modèle : `<document>.example.pdf` (votre
`example.json`) et `<document>.api.pdf` (les données d'exemple de l'API).

Pour voir le résultat pendant l'édition, la CLI Typst (version 0.15.1, celle de l'API) convient :

```bash
typst watch --root . --font-path fonts --ignore-system-fonts \
  --input data="$(cat templates/attestation/example.json)" \
  templates/attestation/template.typ previews/attestation.pdf
```

## Ajouter un document

1. Ici : le dossier `templates/<document>/` et ses trois fichiers.
2. Dans `mairie360-api` : un `documents::Contract` (nom du document + données d'exemple) dans le
   module qui le produit, listé dans `src/documents.rs`, et une copie du modèle dans
   `crates/documents/embedded/templates/<document>/` : l'API démarre avec cette copie et la
   garde tant que le bucket n'a pas de version valide.

La version de l'API passe en premier : un modèle d'un document inconnu de l'API est refusé.

## Publication

| Étape | Ce qui se passe |
| --- | --- |
| Pull request | La CI assemble les modèles, les vérifie avec `document-check` de `mairie360-api:dev`, puis casse chaque modèle (compilation, exemple) et exige que la vérification le refuse. |
| Fusion sur `main` | semantic-release calcule la version (Conventional Commits : `feat:` mineure, `fix:` correctif). L'archive est revérifiée, jointe à la release GitHub `vX.Y.Z` avec son sha256 et publiée dans le bucket de dev. |
| Staging | `gh workflow run promote.yml -R mairie360/Templates -f version=X.Y.Z -f environment=staging` : l'archive de la release (jamais reconstruite), vérifiée avec `mairie360-api:staging`. Seulement une version publiée en dev. |
| Prod | Idem avec `-f environment=prod`, après l'approbation de l'environnement `Prod`, vérifiée avec `mairie360-api:latest`. Seulement une version publiée en staging. |

Chaque publication écrit `templates/bundle.tar.gz` dans le bucket `<org>-templates-<env>`
(bucket versionné, mairie360/Infra).

### Revenir en arrière

Promouvoir à nouveau la version précédente (`promote.yml` avec cette version) : elle a déjà été
publiée dans chaque environnement, les vérifications l'acceptent. Le bucket est versionné, un
objet précédent peut aussi être restauré à la main.

## Comment l'API utilise les modèles

- Au démarrage, l'API charge l'archive (15 s au plus), la garde en mémoire et ne lit jamais le
  bucket pendant une requête. Elle relit ensuite le bucket toutes les
  `DOCUMENT_TEMPLATES_REFRESH_SECS` (300 s par défaut) et ne télécharge l'archive que si elle a
  changé (ETag).
- Chaque modèle d'une nouvelle archive est vérifié (exemple contre schéma, compilation de
  l'exemple et des données de l'API). Un modèle en échec garde le précédent ; les autres sont pris.
- Si le bucket est illisible (panne, mauvaise clé), l'API garde ce qu'elle a. Si elle n'a jamais
  pu le lire, elle utilise la copie des modèles qu'elle embarque : les documents sont toujours
  servis.
- Les journaux (cible `documents`) indiquent la version de chaque modèle et la raison d'un refus,
  jamais les valeurs d'un document.
- Réglages : `DOCUMENT_TEMPLATES_BUCKET` (absent : copie embarquée seulement), `_ACCESS_KEY` /
  `_SECRET_KEY` (clé en lecture seule), `_ENDPOINT` / `_REGION` (par défaut `S3_ENDPOINT` /
  `S3_REGION`), `_OBJECT`, `_REFRESH_SECS`. Deploiment les fournit (`global.templatesBucket`).
- Un PDF indique sa source dans son champ créateur (Creator) : `Mairie 360 - template <document> <version>`.
