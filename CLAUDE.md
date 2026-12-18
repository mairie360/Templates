# CLAUDE.md

Typst templates of the PDF documents of `mairie360-api` (epic MAIR-1263). Read
`docs/en/templates.md` first: layout, rules of a template, publication, API behaviour.

- No code is compiled here: the checks are `mairie360-api document-check` (a subcommand of the API binary, run from its image)
  (same Typst version and data contracts as the API), run by `scripts/preview.sh` and by the
  reusable workflows `templates-cicd.yml` / `templates-promote.yml` of `mairie360/CICD`.
- A template reads only this repository (absolute paths from its root), no package, no
  `today()`, only the fonts of `fonts/`. Values are displayed as text, never evaluated.
- `schema.json` stays strict; `example.json` stays valid and covers the long cases.
- A template of the API's embedded copy (`crates/documents/embedded/` of Mairie360_API) is the
  fallback of the API: change both together when the change matters before a publication.
- Docs are bilingual: `docs/en` and `docs/fr` change together.
- Commits: Conventional Commits (they drive semantic-release), English.
- Workflows pin `mairie360/CICD` by commit SHA with its tag in a comment; `uses:` and
  `cicd_version` carry the same SHA.

## Pull request reviewers

Every PR requests a review from the whole team, minus its author: `CarolinHugo`,
`LAURETbenjamin`, `MathTek` and `Quentintnrl`. `.github/CODEOWNERS` requests them automatically.
