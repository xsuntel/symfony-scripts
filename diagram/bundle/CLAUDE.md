# CLAUDE.md

Technology component reference diagrams. Structure, naming, and category purpose are defined in
`diagram/CLAUDE.md`; this file only lists what is here now.

## Contents

| Path | Contents |
| --- | --- |
| `api/` | Empty placeholder (`.gitkeep`) — API Platform / REST reference diagrams go here |
| `app/symfony/` | One folder per Symfony docs chapter, `{N} - {Chapter}/`, files named `{n}) {topic}.drawio` |
| `cache/redis.drawio` | Redis |
| `database/postgresql.drawio` | PostgreSQL |
| `message/rabbitmq.drawio` | RabbitMQ |
| `server/nginx.drawio` | Nginx |

`app/symfony/` chapters: `1 - Getting Started`, `2 - Architecture`, `4 - Advanced Topics` (console, mailer,
validation, messaging, scheduler, notifications, serialization, translation), and `7 - Utilities` (HTTP client)
hold diagrams; `3 - The Basics`, `5 - Security`, `6 - Front-end`, `8 - Production` are empty placeholders.

## Conventions

- One component per file: `{domain}/{component}.drawio`, where `{domain}` matches the `scripts/bundle/` tree
  (`cache`, `database`, `message`, `server`).
- Keep the chapter numbering; when two diagrams cover one topic, share the number (`4) messaging.drawio`,
  `4) messaging_queues.drawio`).
