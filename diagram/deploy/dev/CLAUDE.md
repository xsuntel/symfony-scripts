# CLAUDE.md

Development-environment flow diagrams — domain page flows and API sequence diagrams. Structure and naming are
defined in `diagram/CLAUDE.md`.

## Status

`app/` is an empty placeholder (`.gitkeep` only). It is meant to mirror the domain structure under `app/src/`,
which does not exist yet.

## Conventions

- Create `app/{Domain}/…` here when the matching domain is first added to `app/src/`, using the domain
  namespace path as-is (e.g. `app/{Domain}/{Feature}/index.drawio`).
- Do not invent domains that are not in `app/src/` — check it first.
