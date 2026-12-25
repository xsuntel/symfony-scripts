# CLAUDE.md

This file configures Claude's behavior for `diagram/`. It is not loaded at session start: Claude Code loads it once a
file under this folder is read or edited, on top of the root `CLAUDE.md`.

## Directory Structure & Path Context

The project infrastructure acts as a wrapper, and the related diagram files live in the `./diagram` directory.

```text
symfony-scripts/                             ← Repository root
└── diagram/                                 ← draw.io
    ├── bundle/                              ← Reference architecture diagrams per technology component (CLAUDE.md)
    │   ├── api/                             ← API Platform / REST reference diagrams (empty placeholder)
    │   ├── app/
    │   │   └── symfony/                     ← Symfony learning diagrams, one folder per docs chapter (1 … 8)
    │   ├── cache/                           ← Redis architecture diagram
    │   ├── database/                        ← PostgreSQL schema and structure diagram
    │   ├── message/                         ← RabbitMQ topology diagram
    │   └── server/                          ← Nginx configuration diagram
    ├── containers/                          ← Docker container layout diagrams
    │   ├── dev/                             ← (empty placeholder; CLAUDE.md)
    │   └── prod/                            ← (empty placeholder; CLAUDE.md)
    ├── deploy/                              ← Deployment environment architecture diagrams
    │   ├── dev/                             ← Domain and feature flow / sequence diagrams (CLAUDE.md)
    │   │   └── app/                         ← Will mirror the app domain structure (empty placeholder)
    │   └── prod/                            ← Production infrastructure layered diagrams (0 - base … 9 - tools; CLAUDE.md)
    │       ├── aws/                         ← AWS layered diagrams (CLAUDE.md)
    │       ├── gcp/                         ← GCP layered diagrams (CLAUDE.md)
    │       └── ncloud/                      ← NAVER Cloud layered diagrams (CLAUDE.md)
    ├── utility/                             ← Docker and Git utility diagrams
    └── CLAUDE.md
```

Each folder marked `(CLAUDE.md)` carries its own `CLAUDE.md` with the file list and conventions for that subtree
(nine `CLAUDE.md` files in total, including this one).

## File Naming Convention

| Location | Convention | Example |
|----------|-----------|---------|
| `bundle/{domain}/` | `{component}.drawio` — `{domain}` mirrors `scripts/bundle/` | `cache/redis.drawio`, `server/nginx.drawio` |
| `bundle/app/symfony/` | `{N} - {Chapter}/{n}) {topic}.drawio` | `4 - Advanced Topics/5) scheduler.drawio` |
| `utility/` | `{tool}.drawio` | `docker.drawio`, `git.drawio` |
| `deploy/dev/app/` | Domain namespace path as-is | `{Domain}/{Feature}/index.drawio` |
| `deploy/prod/{provider}/` | `{N} - {layer}.drawio`; variants of one layer add a suffix | `aws/0 - base.drawio`, `gcp/1 - vpc - serverless_vpc_access.drawio` |

An empty folder keeps a `.gitkeep` so the slot stays in Git (e.g. `bundle/app/symfony/3 - The Basics/`).
One existing exception to the chapter pattern: `bundle/app/symfony/1 - Getting Started/symfony.drawio` has no
`{n})` prefix — leave it, but give new files the prefix.

## Category Purpose

| Category | Purpose |
|---------|---------|
| `bundle/` | Technology component references — infrastructure layout and Symfony learning diagrams |
| `containers/` | Docker container diagrams — container placement per dev/prod environment (none drawn yet) |
| `deploy/dev/` | Development environment flow diagrams — domain page and API sequence diagrams (none drawn yet) |
| `deploy/prod/` | Production infrastructure per cloud provider (`aws/`, `gcp/`, `ncloud/`) — layered diagrams: base, network, app, cache, DB, message, server, CDN, API, tools |
| `utility/` | Developer tooling diagrams — Docker and Git |

## Notes

- `deploy/dev/app/` is meant to mirror the domain structure under `app/src/`. Neither exists yet (`app/` is an empty
  placeholder), so create the matching diagram folder when a domain is first added to `app/src/`.
- `scripts/bundle/` components without a diagram yet: `app/php/` and `server/supervisor/`.
- The three `deploy/prod/{provider}/` trees share the same `0 … 9` layer numbering — keep a layer's number identical
  across providers so the diagrams can be compared side by side.
- Draw.io files can be created and edited directly via the MCP `drawio-tool` server (enabled in
  `.claude/settings.local.json`; e.g. `open_drawio_xml`, `open_drawio_mermaid`, `get_page`/`set_page`).
  `drawio-editor`, which drives an open editor window, is disabled there since 2026-12-25.
  None of their tools is pre-allowed in `.claude/settings.json`, so each call prompts; the file-writing
  `drawio-tool` tools (`create_drawio_file`, `set_page`) are also in `ask`, so they keep prompting even
  if the server is allowed later. The mutating `drawio-editor` tools (`save-document`, `edit-cell`,
  `delete-cell-by-id`, …) are in `ask` as well — see `.claude/rules/utility-claude-code-rule.md` for the full split.
