# Document templates

Français : [../fr/modeles.md](../fr/modeles.md)

This repository holds the [Typst](https://typst.app) templates of the PDF documents that
`mairie360-api` produces (epic MAIR-1263). The first one is the training attestation of the
E-learning module. A template changes the look of a document without a release of the API: it is
published to a bucket that the API reads.

## Layout

```
templates/<document>/
  template.typ    # the layout
  schema.json     # JSON Schema of the data the API sends
  example.json    # sample data, valid against schema.json
fonts/            # fonts shared by every template (only these are used, never system fonts)
assets/           # images and shared Typst files (#import "/assets/x.typ": *)
```

`<document>` is the name the API asks for (`attestation`): lower case, digits and `-` only.

## Writing a template

- The data arrive as one JSON string: start the template with
  `#let data = json(bytes(sys.inputs.at("data")))`.
- Display values as text (`#entry.first_name`, `[#entry.course_title]`): a value is never
  evaluated as Typst code, so an agent named `#exit()` is printed as is.
- Paths are absolute from the root of the repository (`/assets/logo.svg`, `/fonts/...`). A
  template can read nothing outside this repository, cannot download packages
  (`@preview/...`) and has no `today()`: the API sends every date it needs, already formatted.
- Use only the fonts of `fonts/` (add the licence next to a new font).
- Keep `schema.json` strict (`additionalProperties: false`, `required`, bounds): the API checks
  its data against it before every render and answers a server error when they do not match.
- `example.json` must be valid against the schema and show the long cases (long names, missing
  optional values, several pages).

The API also renders its own sample data (its data contract) with each new template: a schema
that refuses what the API sends, or a template that does not compile with it, is refused.

## Preview on your machine

With docker and read access to the API images:

```bash
scripts/preview.sh                 # mairie360-api:dev
API_TAG=staging scripts/preview.sh
```

It runs `mairie360-api document-check` from the API image, the exact checks of the CI and of the API, and
writes into `previews/` two PDFs per template: `<document>.example.pdf` (your `example.json`)
and `<document>.api.pdf` (the API's sample data).

To see the result while you edit, the Typst CLI (version 0.15.1, the API's) works too:

```bash
typst watch --root . --font-path fonts --ignore-system-fonts \
  --input data="$(cat templates/attestation/example.json)" \
  templates/attestation/template.typ previews/attestation.pdf
```

## Adding a document

1. In this repository: the folder `templates/<document>/` with its three files.
2. In `mairie360-api`: a `documents::Contract` (document name + sample data) for the module that
   produces it, listed in `src/documents.rs`, and a copy of the template in
   `crates/documents/embedded/templates/<document>/`: the API starts with that copy and keeps
   it while the bucket has no valid version.

The API release must come first: a template for a document the API does not know is refused.

## Publication

| Step | What happens |
| --- | --- |
| Pull request | The CI bundles the templates, checks them with `document-check` of `mairie360-api:dev`, then breaks each template (compilation, example) and requires the check to refuse it. |
| Merge on `main` | semantic-release computes the version (Conventional Commits: `feat:` minor, `fix:` patch). The bundle is checked again, attached to the GitHub release `vX.Y.Z` with its sha256 and published to the dev bucket. |
| Staging | `gh workflow run promote.yml -R mairie360/Templates -f version=X.Y.Z -f environment=staging`: the asset of the release (never rebuilt), checked with `mairie360-api:staging`. Only a version published on dev. |
| Prod | Same with `-f environment=prod`, after the approval of the `Prod` environment, checked with `mairie360-api:latest`. Only a version published on staging. |

Each publication writes `templates/bundle.tar.gz` in the bucket `<org>-templates-<env>`
(versioned bucket, mairie360/Infra).

### Rolling back

Promote the previous version again (`promote.yml` with that version): it was already published
on each environment, so the checks accept it. The bucket is versioned, a previous object can also
be restored by hand.

## How the API uses the templates

- At startup the API loads the bundle (15 s at most), keeps it in memory and never reads the
  bucket during a request. It then reads the bucket every `DOCUMENT_TEMPLATES_REFRESH_SECS`
  (300 s by default) and downloads the bundle only when it changed (ETag).
- Each template of a new bundle is checked (example against schema, compilation of the example
  and of the API's sample data). A template that fails keeps the previous one; the others are
  taken.
- When the bucket cannot be read (outage, wrong key), the API keeps what it has. When it never
  could, it uses the copy of the templates it embeds: documents are always served.
- The logs (`documents` target) say which version each template comes from and why one was
  refused, never the values of a document.
- Settings: `DOCUMENT_TEMPLATES_BUCKET` (unset: embedded copy only), `_ACCESS_KEY` /
  `_SECRET_KEY` (read-only key), `_ENDPOINT` / `_REGION` (default `S3_ENDPOINT` /
  `S3_REGION`), `_OBJECT`, `_REFRESH_SECS`. Deploiment sets them (`global.templatesBucket`).
- A PDF carries its source in its creator field: `Mairie 360 - template <document> <version>`.
