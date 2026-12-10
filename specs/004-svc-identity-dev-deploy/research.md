# Research: Run the identity service in the dev environment

**Feature**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md) · **Date**: 2026-12-02

Sources: `ipxos-ai/ipx-cd` at `origin/main` `420a2c26` (`dev-ipxosai-services/` and
`RUNBOOK.ops-jobs.md`), `ipxos-ai/svc-identity` at `origin/main` `a2bc94f`,
`ipxos-ai/svc-crm-factory` `src/db/prismaPgAdapter.ts`, and GHCR package versions of
`svc-identity`. The design decisions in ADR-0002 are taken as given and are not re-argued here.

## R1. The running service ignores `?schema=identity` (blocking, needs a code fix)

**Finding**: `svc-identity/src/db/prisma.ts` builds `new PrismaPg({ connectionString })` and passes
nothing else. With Prisma 7 driver adapters, the `schema` query parameter in the URL is **not**
applied to queries:

- The Prisma CLI (`prisma migrate deploy`, used by the Job) does honour `?schema=`, so it creates
  `identity.platform_user` and `identity.identity_link`.
- The running service's model queries are not schema-qualified, and its connection `search_path`
  stays the default (`"$user", public`), so it queries `public.platform_user`. Every
  `POST /v1/users/me` then fails with `42P01 relation does not exist` (`500 internal_error`). `/ready`
  still passes, because `SELECT 1` needs no table.

svc-crm-factory hit exactly this in dev (claim-next `42P01`). Its fix, `prismaPgAdapter.ts`, passes
the adapter's `schema` option **and** sets `search_path` through libpq `options`. Both are needed: the
first covers model queries, the second `$queryRaw`. svc-identity's local `.env.example` has no
`?schema=` (everything in `public`), so its 44 integration tests could not catch this.

**Decision** (proposed input to IPX-12004's `ipx-discuss`, which may change it; Principle II): Fix it in svc-identity before the first rollout, on a new Linear sub-issue of
IPX-9499 ([IPX-12004](https://linear.app/ipxos-ai/issue/IPX-12004)), through `ipx-discuss` → `ipx-fix` (Constitution II and III). The fix ports
svc-crm-factory's `buildPgConfig` and `createPrismaPgAdapter` pattern, accepting only a schema
identifier that matches `[A-Za-z_][A-Za-z0-9_]{0,62}`. Behaviour without `?schema=` (the local
profile) is unchanged. Test-first:

- a unit test that the adapter receives `{ schema: "identity" }` and `search_path` options for an
  `identity` URL, and neither for a URL without a schema;
- an integration test that runs the migration and the resolve-or-create flow against a
  `?schema=identity` URL on the Compose Postgres.

The image pinned for dev is the one CI publishes from that merge (R3).

**Alternatives considered**:
- *Name the app role `identity` so `"$user"` in the default `search_path` resolves to the schema.*
  Rejected: it works by accident, the role name becomes load-bearing, and model queries still run
  unqualified.
- *Set `search_path` on the role (`ALTER ROLE … SET search_path = identity`) during provisioning.*
  Rejected as the fix, kept as optional defence in depth: it is invisible to the repository and to
  reviewers, and staging would have to remember to repeat it.
- *Put the tables in `public` of a dedicated database.* Rejected: it contradicts ADR-0002 decision 3
  (shared dev Postgres, schema `identity`) and the Job's schema guard.

## R2. Sentry environment tag

**Finding**: `src/instrument.ts` passes `environment: config.environment` explicitly. In dev that is
`development`, and the `SENTRY_ENVIRONMENT: ipx-dev` value the ticket puts in the values is
ignored, because an explicit option wins over the SDK's environment-variable fallback. The
observability spec expects `environment = ipx-dev`, as the other dev services report.

**Decision**: In the same svc-identity fix, add an optional `SENTRY_ENVIRONMENT` to the zod config
and use `SENTRY_ENVIRONMENT ?? ENVIRONMENT` for Sentry's environment. It is small, it is in the same
file family, and it keeps one image for the rollout.

**Alternatives considered**: Accept `development` as the tag. Rejected: it breaks the dev/staging
separation the observability spec relies on, and dashboards filter on `ipx-dev`.

## R3. Image tag to pin

**Finding**: GHCR `ghcr.io/ipxos-ai/svc-identity` holds `a2bc94f` (tags `latest`, `main`, `a2bc94f`;
2026-11-15), built by the IPX-10626 publish workflow. Its runtime image ships `prisma` and `dotenv`
as production dependencies, plus `prisma/`, `prisma.config.ts` and `start.sh` (no migration on
boot). So `npx prisma migrate deploy` and `npx prisma db execute` work inside it, which is what the
Job needs.

**Decision**: Pin the short SHA that CI publishes when the R1/R2 fix merges, never `latest` or
`main`. `a2bc94f` is **not** used: it would migrate correctly but fail every request (R1). Before
each ipx-cd change merges, confirm the tag exists with
`gh api orgs/ipxos-ai/packages/container/svc-identity/versions`.

## R4. Service stanza (change 1 and change 3)

**Decision**: Copy the svc-crm-factory stanza in `values-dev.yaml`. It is the closest sibling:
ClusterIP, no VirtualService, `/health` liveness, `/ready` readiness, `envFrom` of a
`*-secrets` Secret. The values follow the ticket:

- port 4024 and 1 replica;
- requests `100m`/`256Mi`, limits `1`/`512Mi`;
- probes as in LLD §10;
- env `ENVIRONMENT: development`, `PORT: "4024"`, `LOG_LEVEL: info`, `SENTRY_DSN` (from IPX-10627)
  and `SENTRY_ENVIRONMENT: ipx-dev`.

There is no `JWT_*` and no auth-off flag (Constitution IV). `IDENTITY_ISSUER`, `IDENTITY_AUDIENCE`
and `DATABASE_URL` come only from `svc-identity-secrets` (ADR-0002 decision 5). See
[contracts/ipx-cd-values.md](contracts/ipx-cd-values.md).

**Why the stanza must exist in change 1 even though it is disabled**: the Job template resolves
`imageRef: svc-identity` from `services.svc-identity.image`, and fails the render if that service
key or its image is absent (`templates/job.yaml` lines 56–70). The ops chain includes
`values-dev.yaml`, so the disabled stanza carries the image for the Job.

## R5. Secret connection

**Finding**: `templates/infisical-secrets.yaml` renders one `InfisicalSecret` per
`infisicalSecrets` entry in the workload chain, whether or not the service is enabled. It uses the
shared project ID and `infisical-universal-auth`, with `creationPolicy: Orphan`.

**Decision**: Add `infisical-svc-identity` (`secretsPath: /svc-identity`, `envSlug: dev`,
`k8sSecretName: svc-identity-secrets`) in change 1. Gate: the Infisical folder must exist with all
three keys **before** change 1 merges (spec edge case, FR-018). The Orphan policy means a later
revert leaves the Kubernetes Secret in place. That is acceptable, and the rollback procedure notes it.

## R6. Migration Job

**Decision**: `job-migrate-identity` is a disabled catalog entry in `values-dev-ops-jobs.yaml`, a
copy of `job-migrate-crm-factory` with these settings:

- `backoffLimit: 1` and `activeDeadlineSeconds: 600`;
- the Istio sidecar lifecycle settings (`shutdownIstioProxyOnExit` and
  `holdApplicationUntilProxyStarts`), which the runbook requires for every dev Job;
- `imageRef: svc-identity` and `envFrom: svc-identity-secrets`;
- a script that first runs the allow-list guard (exactly one `schema` parameter, equal to
  `identity`), then `SELECT 1`, then `DATABASE_PREFLIGHT connectivity=ok schema=identity`, then
  `npx prisma migrate deploy`.

Arming happens in `values-dev-ops-run.yaml` (`enabled: true`, fresh `runId` in the format
`YYYYMMDD-NNN`), and disarming in a follow-up change. The guard runs before any DDL and accepts one
schema only, as the runbook's "Chart safeguards" section prefers over a denylist. The Job name
`job-migrate-identity-<runId>` stays well under 63 characters.

**Alternatives considered**: a Helm pre-install hook, or migrating at boot. Both were rejected in
ADR-0002 and are not reopened.

## R7. Mesh policy

**Finding**: `templates/authorizationpolicy.yaml` holds hand-written per-service policies, all with
`action: AUDIT`, gated by `authorizationPolicies.enabled`. That setting is true in `values.yaml` and
false in the ops-run overlay. Workloads run under a ServiceAccount named after their service key
(`templates/deployment.yaml` line 93), so the ipx-ops principal is
`cluster.local/ns/dev-ipxosai/sa/web-ipx-ops`. Comments in the chart and in `values-dev.yaml` say
the namespace runs Istio **ambient** (ztunnel). The runbook says `istio-injection: enabled`, but the
chart does not create the dev namespace (`createNamespace: false`), so its label is not in the
repository.

**Decision**: Add a `svc-identity-ingress` block to the template, in the style of the
svc-business-date block. It has `action: AUDIT`, the selector `app: svc-identity`, one principal
(`web-ipx-ops`) and no gateway principal, because the service has no public route. A comment cites
ADR-0002 decision 4 and IPX-10628. It goes in change 1: an AUDIT policy whose selector matches no
pod is inert, so the render diff can be reviewed early. LLD §5 is updated in the same change, as the
ADR constraint requires.

**Open check (task, read-only)**: before the US4 verification, confirm where AUDIT denials appear.
Run `kubectl get ns dev-ipxosai --show-labels` (ambient means ztunnel logs in `istio-system`; sidecar
means the Envoy access log of the callee). The quickstart covers both.

## R8. Shared dev Postgres provisioning (IPX-10627)

**Finding**: the dev app databases live on `devcore-ipxosai-postgresql.devcore-ipxosai.svc.cluster.local:5432`.
There is no ipx-cd Job that creates roles or schemas: the only owner-credential Job
(`job-migrate-web-beacon`) uses `infra-postgres-dev-secrets` for one service's DDL. Factory roles
were created by an operator by hand.

**Decision**: Run IPX-10627's database step by hand as an operator, with the developer or a
delegate who holds Postgres admin access:

- `CREATE SCHEMA identity` in the shared app database;
- `CREATE ROLE svc_identity_app LOGIN PASSWORD …`;
- `GRANT USAGE, CREATE ON SCHEMA identity`, plus default privileges on that schema only;
- `REVOKE` of the role's access to `public` and to every other schema.

The role is not named `identity` (see R1). It needs `CREATE` on its schema because the same role
runs `migrate deploy`. This matches "the DDL rights that `prisma migrate deploy` uses on that schema
only" in IPX-10627, and how the factory roles are set up. The exact SQL is kept in
[contracts/prerequisites.md](contracts/prerequisites.md). Nothing secret is written to the
repository. The password goes only into Infisical.

**Alternatives considered**: a new ipx-cd Job using the owner secret. Rejected: there is no
precedent, it puts owner-level DDL for roles under Argo, and a one-off is simpler by hand with a
written check.

## R9. Dev identity provider values (IPX-9497, dev half)

**Finding**: spec 001's dev tasks (T006–T012, T014) are still open. IPX-9500's rehearsal used the
sandbox tenant `dev-ipxos-play`, not `ipx-platform-dev`.

**Decision**: complete spec 001's dev tasks first, then write `IDENTITY_ISSUER` (the tenant's
discovery `issuer`, byte-exact, with a trailing `/`, which the svc-identity config requires) and
`IDENTITY_AUDIENCE=svc-identity` to Infisical `/svc-identity` (dev). The staging half of IPX-9497 is
not on this feature's path. Using the sandbox tenant for dev was rejected: dev's issuer must be the
one ipx-ops will use in dev (IPX-9500).

## R10. Offline and local verification of the refusal paths

**Decision**:
- **FR-005 (missing secret)**: run the pinned image locally with `docker run` with the environment
  variables set except `DATABASE_URL`, and again except `IDENTITY_ISSUER`. Expect a non-zero exit, a
  log naming the key and no value, and no database connection attempted.
- **FR-007 (wrong schema)**: run the rendered Job script locally against the Compose Postgres from
  the svc-identity repository with `?schema=public`, with no `schema`, and with `schema` twice.
  Expect exit 1 before `prisma migrate deploy`, and `_prisma_migrations` absent or unchanged.

Neither is demonstrated on shared dev (spec SC-007).

## R11. Rendering and the diff check (FR-011)

**Decision**: for each change, render both chains locally with `helm template` (helm v4.1.1 is
installed) at `origin/main` and on the branch, then `diff`:

- workload chain: `values.yaml` + `values-dev.yaml` + `values-workloads.yaml`;
- ops chain: `values.yaml` + `values-dev.yaml` + `values-dev-ops-jobs.yaml` +
  `values-dev-ops-run.yaml`.

Every changed resource must be named `svc-identity*`, `infisical-svc-identity` or
`job-migrate-identity*`. Anything else fails the check.

## R12. Rollback

**Decision**: LLD §17 documents rollback:
- **Switch off**: revert the enable change (`enabled: false`). Argo prunes the Deployment and
  Service. The schema, rows and Secret stay (Orphan).
- **Image rollback**: allowed only to a tag whose migrations are all applied and that tolerates the
  current schema. Otherwise switch off instead (observability spec "Rollback" row).
- **Full removal**: remove the stanza, the `infisical-svc-identity` entry and the policy block. The
  schema and role stay until a separate approved reset.
