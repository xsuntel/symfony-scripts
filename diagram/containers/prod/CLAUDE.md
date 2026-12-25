# CLAUDE.md

Docker container layout diagrams for the **prod** environment. Structure and naming are defined in
`diagram/CLAUDE.md`.

## Status

Empty placeholder (`.gitkeep` only) — no diagram has been drawn yet.

## Source of truth

Draw from the configuration, not from memory: `scripts/containers/prod/` and its `CLAUDE.md`
(single PHP-FPM + Nginx + Supervisor container, port 8080, attached to `symfony_back-end`).
