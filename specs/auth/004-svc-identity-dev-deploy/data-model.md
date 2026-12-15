# Data Model: Run the identity service in the dev environment

**Feature**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

This feature adds no tables. The service's tables (`platform_user`, `identity_link`) are defined in
[specs/auth/002-svc-identity/data-model.md](../002-svc-identity/data-model.md) and are created in dev by
its single existing migration. Below are the deployment entities from the spec, with their fields,
the rules that apply and their states.

## Identity service deployment (dev)

| Field | Value | Rule |
|---|---|---|
| Service key | `svc-identity` | ServiceAccount, Service and `app` label all take this name |
| Image | `ghcr.io/ipxos-ai/svc-identity:<short-sha>` | Must exist in GHCR before merge; must include the R1/R2 fix |
| Enabled | `false` → `true` | `true` only in change 3, after a verified migration (FR-008) |
| Replicas | 1 | |
| Port | 4024 (ClusterIP) | No VirtualService (FR-002) |
| Liveness | `GET /health` | Static (FR-009) |
| Readiness | `GET /ready` | Postgres `SELECT 1` only, never Auth0 (FR-009) |
| Config source | values env + `envFrom: svc-identity-secrets` | No credential in values (FR-004) |

**States**: *absent* → *declared, disabled* (change 1) → *enabled* (change 3) → *healthy* (SC-001).
A rollback returns it to *declared, disabled*.

## Secret settings (Infisical `/svc-identity`, env `dev`)

| Key | Content | Rule |
|---|---|---|
| `DATABASE_URL` | `postgresql://svc_identity_app:…@devcore-ipxosai-postgresql.devcore-ipxosai.svc.cluster.local:5432/<db>?schema=identity` | Exactly one `schema=identity` (FR-007, FR-018) |
| `IDENTITY_ISSUER` | ipx-platform-dev tenant discovery `issuer` | Byte-exact, ends in `/` (FR-018) |
| `IDENTITY_AUDIENCE` | `svc-identity` | No whitespace |

No client ID or secret. The Kubernetes Secret `svc-identity-secrets` is synced by
`infisical-svc-identity` (resync every 60 s, `creationPolicy: Orphan`).

## Database role and area (shared dev Postgres)

| Item | Value | Rule |
|---|---|---|
| Schema | `identity` | Owned by the identity service alone |
| Role | `svc_identity_app` (LOGIN) | `USAGE` and `CREATE` on `identity` only, with no access to `public` or any sibling schema (FR-017, SC-008) |

## Preparation step (`job-migrate-identity`)

| Field | Value |
|---|---|
| Catalog | `values-dev-ops-jobs.yaml`, `enabled: false` |
| Run overlay | `values-dev-ops-run.yaml`, `enabled: true` plus a fresh `runId` (`YYYYMMDD-NNN`) |
| Image | `imageRef: svc-identity` (the Deployment's pinned tag) |
| Guard | Exactly one `schema` parameter, equal to `identity`, checked before any SQL |
| Deadline | `activeDeadlineSeconds: 600`, `backoffLimit: 1` |

**States**: *catalogued (disabled)* → *armed* (runId R) → *Succeeded* or *Failed* → *disarmed*
(pruned). A failure or an ambiguous result is a gate: investigate (runbook R1 for `P3009`), then
re-arm with a **new** runId.

## Structure change record (`identity._prisma_migrations`)

After a successful run: one row, `20261105090000_init_platform_user_identity_link`, with
`finished_at` set and `rolled_back_at` null (SC-003).

## Network policy entry (`svc-identity-ingress`)

| Field | Value |
|---|---|
| Action | `AUDIT` |
| Selector | `app: svc-identity` |
| Principals | `cluster.local/ns/dev-ipxosai/sa/web-ipx-ops` (only) |

Moves to `ALLOW` only in IPX-10628.

## Error-tracking project

Sentry project `svc-identity`. Its DSN goes in `values-dev.yaml` (`SENTRY_DSN`, the same pattern as
siblings: a DSN is not treated as a secret in this repository). Events carry the environment tag
`ipx-dev` (R2).
