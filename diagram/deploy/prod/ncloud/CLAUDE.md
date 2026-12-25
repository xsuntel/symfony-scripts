# CLAUDE.md

NAVER Cloud production infrastructure, as layered diagrams `0 - base.drawio` … `9 - tools.drawio` (one file per
layer, `1 - vpc.drawio` for the network). Layer numbering is defined in `diagram/deploy/prod/CLAUDE.md`.

Matching scripts: `scripts/deploy/prod/ncloud/compute/` (VM target: `deploy.sh`, `status.sh`) and
`scripts/deploy/prod/ncloud/base/app.sh`. Keep a diagram in step with the script it depicts.
