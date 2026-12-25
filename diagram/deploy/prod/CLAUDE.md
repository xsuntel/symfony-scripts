# CLAUDE.md

Production infrastructure diagrams, one directory per cloud provider. Structure and naming are defined in
`diagram/CLAUDE.md`.

## Layer numbering (shared by every provider)

| No. | Layer | No. | Layer |
| --- | --- | --- | --- |
| 0 | base | 5 | message |
| 1 | vpc | 6 | server |
| 2 | app | 7 | global_cdn |
| 3 | cache | 8 | api |
| 4 | database | 9 | tools |

Files are named `{N} - {layer}.drawio`. Keep a layer's number identical across `aws/`, `gcp/`, and `ncloud/`
so diagrams can be compared side by side; a variant of one layer adds a suffix
(`1 - vpc - serverless_vpc_access.drawio`) rather than a new number.

## Providers

| Directory | Matching deploy scripts |
| --- | --- |
| `aws/` | `scripts/deploy/prod/aws/` (ecs, elasticbeanstalk, lightsail/ubuntu) |
| `gcp/` | `scripts/deploy/prod/gcp/cloud_run/` — project default |
| `ncloud/` | `scripts/deploy/prod/ncloud/` (compute, `base/app.sh`) |
