# CLAUDE.md

AWS production infrastructure, as layered diagrams `0 - base.drawio` … `9 - tools.drawio` (one file per layer,
`1 - vpc.drawio` for the network). Layer numbering is defined in `diagram/deploy/prod/CLAUDE.md`.

Matching scripts: `scripts/deploy/prod/aws/` — `ecs/` (the container target), `elasticbeanstalk/`,
`lightsail/ubuntu/`, plus `base/` (`_cli.sh`, `_s3.sh`). Keep a diagram in step with the script it depicts.
