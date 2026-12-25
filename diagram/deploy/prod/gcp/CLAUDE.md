# CLAUDE.md

GCP production infrastructure — the **project default target** (Cloud Run). Layered diagrams
`0 - base.drawio` … `9 - tools.drawio`; layer numbering is defined in `diagram/deploy/prod/CLAUDE.md`.

Layer 1 has two variants: `1 - vpc - base.drawio` and `1 - vpc - serverless_vpc_access.drawio`.

Matching scripts: `scripts/deploy/prod/gcp/cloud_run/deploy.sh`, plus `base/` (`_cli.sh`, `_cloud_storage.sh`).
Keep a diagram in step with the script it depicts.
