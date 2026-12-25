---
paths:
  - ".claude/settings.json"
  - ".claude/settings.local.json"
  - ".claude/scripts/**"
---

# Claude Code Settings Rules

These rules cover **changing the Claude Code settings and the status line script of this repository**: protected paths, the status line, and
which MCP tools prompt. They were moved out of the root `CLAUDE.md` on 2026-12-25 so that they load only when needed. The inventory of
`.claude/`, the prompted Git operations, the read-denied files and the denied commands stay in the root `CLAUDE.md`, section "Claude Code
Tooling", which remains the source of truth for them.

## Protected paths

**Protected paths.** Claude Code treats `.claude/`, `.git/`, `.vscode/` and `.idea/` as protected: no `allow` rule
pre-approves a write there, so the `Edit(.claude/tmp/**/*)` entry has no effect. Default mode prompts, and auto
mode leaves the write to its classifier (code.claude.com/docs/en/permission-modes, "Protected paths", checked
2026-12-22). The file `.mcp.json` is protected as well (checked 2026-12-25): `Read(.mcp.json)` and `Edit(.mcp.json)` moved from
`deny` to `allow` that day at the user's request, so Claude can edit it, but the edit still goes through that prompt or classifier.
Check `command`, `args` and `env` before you approve one — Claude Code runs what the file names.

## Status line script

**Status line script.** It reads the Claude OAuth token (`CLAUDE_CODE_OAUTH_TOKEN` → macOS Keychain →
`~/.claude/.credentials.json` → GNOME Keyring) and sends it only to `api.anthropic.com/api/oauth/usage`
(at most once per 60 s; never printed or cached). The token reaches `curl` on stdin (`-H @-`), not argv,
so it never shows up in `ps`, and the script runs under `umask 077`, so files it newly creates in
`/tmp/claude/` are owner-only. A `>` rewrite keeps an existing file's mode, so on a machine where
`/tmp/claude/` predates that line, the user runs `chmod 700 /tmp/claude && chmod 600 /tmp/claude/statusline-*`
once (this machine: already `700`/`600`, measured 2026-12-22). Because `settings.json` `env` sets
`STATUSLINE_CHECK_UPDATES=true`, it also queries the GitHub Releases API once a day; caches live in
`/tmp/claude/`. Dependencies: `jq`, `curl`, `git`, and `shasum` or `sha256sum`. When it shows
"Update available … Tell Claude: update it", do not overwrite the file wholesale — that drops the local
fixes. Apply the new upstream version, re-apply the fix list in `~/.claude/scripts/CLAUDE.md`
(`statusline.sh` section), and keep both copies identical except for header line 2 —
`diff ~/.claude/scripts/statusline.sh .claude/scripts/statusline.sh` must report only `2c2`. To run it by
hand without overwriting the shared usage cache in `/tmp/claude/`, give it its own config directory:
`CLAUDE_CONFIG_DIR="$(mktemp -d -p .claude/tmp)" STATUSLINE_CHECK_UPDATES=false env -u CLAUDE_CODE_OAUTH_TOKEN bash .claude/scripts/statusline.sh < sample.json`
(the leftover directory stays in the gitignored `.claude/tmp/`). This is not fully offline: the GNOME
Keyring lookup ignores `CLAUDE_CONFIG_DIR`, so on Linux it can still call the usage API with the real token.

## MCP servers and prompts

Only `drawio-tool` is enabled on this machine. The other four servers are listed in `disabledMcpjsonServers` of
`.claude/settings.local.json` since 2026-12-25; the rules below apply to them again once they are enabled.

The Redis, PostgreSQL, and RabbitMQ MCP servers point at the loopback dev stack
(`scripts/containers/dev/`). `settings.json` `ask` is the source of truth for which of their tools
prompt: every Redis tool, PostgreSQL `query` (it can run DML), and every RabbitMQ tool that mutates
state — including `get-queue-messages`, which consumes messages when it acknowledges them, and
`get-rebalance-queues`, kept there defensively because whether it only reads the rebalance status or
triggers a rebalance has not been verified. No MCP
tool is in `allow` (project or user scope), so the remaining read-only tools — RabbitMQ `get-*`/`list-*`
included — also prompt in default mode, while auto mode leaves them to its classifier. The `ask` entries
prompt in both modes, and they keep a future server-wide `allow` from auto-approving a mutating tool
(`ask` wins over `allow`). The same applies to `drawio-tool`: its two
file-writing tools, `create_drawio_file` and `set_page`, are in `ask`; the rest (`get_page`,
`list_pages`, `search_shapes`, `get_drawio_reference`, and the `open_drawio_*` tools that open a
diagram in the editor) write nothing locally. `drawio-editor` follows the same split: its 19 mutating
tools (`add-*`, `create-*`, `copy-page`, `rename-page`, `edit-*`, `set-cell-*`, `set-document-title`,
`move-cell-to-layer`, `delete-cell-by-id`, `import-*`, `export-diagram`, `save-document`) are in `ask`; the
`get-*` / `list-*` readers, `show-diagram` and `set-active-layer` (editor view state only) are not. When a new
MCP server or tool is added, classify it there rather than in this file.
