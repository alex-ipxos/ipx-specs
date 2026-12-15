# Implementation Plan: Run the identity service in the dev environment

**Branch**: `004-svc-identity-dev-deploy` (spec, in `ipx-specs`). Delivery branches:
`feat/ipx-9499-svc-identity-{declare,migrate-arm,migrate-disarm,enable}` in `ipxos-ai/ipx-cd` (one per
change), and the `ipx-branch` branch for IPX-12004 in `ipxos-ai/svc-identity` | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/auth/004-svc-identity-dev-deploy/spec.md`. Linear IPX-9499,
with IPX-10627 and the dev half of IPX-9497 (owned by the developer since 2026-12-02). Canon
TRU.IAM.R66, TRU.IAM.R68 (network half). Design record: svc-identity ADR-0002, the IPX-9499
sequences and observability spec, and the LLD `ipx-cd/docs/services/svc-identity.md`.

## Summary

Deploy svc-identity to `dev-ipxosai` through ipx-cd and Argo CD, following ADR-0002, after the
shared prerequisites are provisioned. Research found one **blocking defect** that the ticket did not
know about. The service ignores `?schema=identity` at runtime (research R1). The migration would
create the tables in `identity`, but the service would query `public` and fail every sign-in. So the
plan adds a small svc-identity fix, on a new sub-issue, before the rollout. The same fix also makes
Sentry report the `ipx-dev` environment (R2). Delivery, in order:

1. **Prerequisites** (live, approved one at a time, done by the developer or a delegate): the dev
   Auth0 tenant (spec 001), the Postgres role and schema, the Infisical folder and the Sentry project.
2. **svc-identity fix** through `ipx-discuss` → `ipx-fix` → PR. Merging it publishes the image to pin.
3. **ipx-cd change 1**: the service declared but disabled, `infisical-svc-identity`, the
   `job-migrate-identity` catalog entry, the AUDIT policy, and LLD §4/§5/§8.
4. **ipx-cd change 2a/2b**: arm the migration, verify, disarm.
5. **ipx-cd change 3**: switch on, the LLD in its deployed state, then the smoke sign-in and the
   AUDIT checks.

`<tag>` = `2527751` (IPX-12004 merge commit, ipxos-ai/svc-identity#5; published to
`ghcr.io/ipxos-ai/svc-identity` on 2026-12-09).

## Technical Context

**Language/Version**:
- ipx-cd: Helm chart values (YAML) and Go-template.
- svc-identity fix: TypeScript 6, Node 22 (the existing stack, unchanged).

**Primary Dependencies**:
- Helm v4 (local render), Argo CD (`dev-ipxosai`, `dev-ipxosai-ops`), Istio (`AuthorizationPolicy`,
  AUDIT) and the Infisical operator (`InfisicalSecret`).
- svc-identity: `@prisma/adapter-pg` 7 and `@sentry/node` 10.

**Storage**: the shared dev Postgres (`devcore-ipxosai-postgresql`), schema `identity`, role
`svc_identity_app` (research R8). The tables are those of spec 002. No new migration.

**Testing**:
- svc-identity fix: Jest, test-first (unit test for the adapter config, integration test with
  `?schema=identity`; Constitution IX).
- ipx-cd: `helm template` renders of both chains, with a diff against `origin/main` (R11).
- Refusal paths: local `docker run` (R10).
- Live: [quickstart.md](quickstart.md) steps 4–7.

**Local profile for the svc-identity fix** (Principle VIII, workflow step 6), unchanged by this
feature:
- **Compose** (`docker-compose.db.yml`): `postgres:16-alpine` on host port 5446, and `local-idp`
  (the issuer `http://localhost:9024/`) on 9024.
- **Service**: runs on the host with `npm run dev`, on port 4024.
- **Local stubs**: `local-idp`, for both JWKS and `/userinfo`.
- **New**: quickstart §1 runs the same stack with `?schema=identity` to prove the fix locally. The
  default `.env.example` URL stays schema-less.

**Target Platform**: Kubernetes namespace `dev-ipxosai` (GKE since 2026-12-01), Istio mesh.

**Project Type**: deployment configuration, plus a small fix to a service.

**Performance Goals**: dev only, not an SLO. `POST /v1/users/me` under 3.5 s on first sign-in and
under 0.5 s for a returning user (SC-002, observability spec NFRs).

**Constraints**:
- **Migration order**: the Job runs before the Deployment is enabled, in a separate change.
- **Readiness**: checks Postgres only, never Auth0.
- **No public route**, and no credential in values.
- **Mesh policy**: AUDIT only.
- **Diff scope**: every change touches only svc-identity resources.
- **Approvals**: each merge or live step waits for the developer's approval.

**Scale/Scope**: 1 replica, fewer than 100 operators. There are 4 ipx-cd PRs (1, 2a, 2b, 3) and 1
svc-identity PR, plus 4 live prerequisite steps.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Principle | Pre-research | Post-design |
|---|---|---|
| I. Canon is the source | ✅ TRU.IAM.R66, R68 (network half), from the ticket and ADR-0002. Nothing invented. | ✅ The fix (R1) adds no requirement. It makes R66 work as already specified. |
| II. Discuss before building | ✅ IPX-9499 was discussed by its previous owner on 2026-11-12 (ADR-0002, LLD review). IPX-10627 was defined in that same discuss. | ✅ IPX-12004 gets its own `ipx-discuss` (T007) before any code. Research R1/R2 and T009–T013 are proposed input to it, not decisions, and T007 reconciles them with its outcome. |
| III. Code only through ipx-fix | ✅ ipx-cd values and docs are deployment configuration, not application code. | ✅ The R1/R2 svc-identity change goes through `ipx-fix` (RED/GREEN). |
| IV. Tokens verified in service | ✅ Unchanged. No auth-off flag, and the issuer and audience come from Infisical. | ✅ The fix does not touch token verification. |
| V. Subject from the token | ✅ Unchanged (the service ignores the body). | ✅ |
| VI. No roles yet | ✅ No roles or scopes. The AUDIT policy is network-only. | ✅ |
| VII. Progress in Linear | ✅ The specify, plan and tasks comments were posted on 2026-12-02 (T001–T003). | ✅ IPX-9499 and IPX-10627 are assigned. IPX-12004 is filed and blocks IPX-9499. Tasks name their tickets, and Spec Kit makes no Done transition (T025). |
| VIII. Runs locally | ✅ Unchanged for the service. | ✅ The fix keeps the no-schema local profile identical, and quickstart step 1 also proves the `?schema=` path locally. |
| IX. Strict, layered, tested | n/a (configuration) | ✅ The fix stays in `src/db/` and `src/config/`, test-first, and keeps the coverage floor. |
| Workflow 8: branches only, no deploy without approval | ✅ | ✅ See Delivery constraints. |

No violation needs justifying. The two ⚠️ items are open actions, not waivers.

## Workspace

- Spec: `ipx-specs`, branch `004-svc-identity-dev-deploy`, folder `specs/auth/004-svc-identity-dev-deploy/`.
- ipx-cd: a new worktree `ipx-specs/repos/ipx-cd-9499` from `origin/main`, with one branch per
  change: `feat/ipx-9499-svc-identity-declare`, `…-migrate-arm`, `…-migrate-disarm` and
  `…-enable`. The existing `repos/ipx-cd` worktree belongs to IPX-9497 and is left alone.
- svc-identity: a new worktree `ipx-specs/repos/svc-identity-9499` from `origin/main`, with the
  branch named by `ipx-branch` for the sub-issue. `repos/svc-identity-t066` is left alone.
- Governance pointers are registered from inside each worktree before any `ipx-*` turn.

## Delivery constraints

- All work is on branches. Nothing is merged without the developer's explicit approval: no
  svc-identity PR (its merge publishes an image) and no ipx-cd PR (its merge deploys through Argo).
- The live prerequisite steps (Auth0 tenant, Postgres, Infisical, Sentry) each need approval before
  they run, and can be delegated. A delegate's work is recorded on the ticket and checked by the
  developer.
- Order gates:
  - P1–P4 pass before change 1 merges.
  - The fix image exists in GHCR before change 1 merges.
  - Change 2a's Job has `Succeeded`, with the migration row verified, before 2b.
  - 2b merges before change 3.
  - Change 3 is never combined with arming.
- No other app in dev may change health because of a change. If one does, stop and revert.
- `argocd.ipxos.dev` sits behind Cloudflare Access: confirm the Job's `Succeeded` state in Argo
  before the disarm merges (runbook lesson of 2026-11-30).

## Project Structure

### Documentation (this feature)

```text
specs/auth/004-svc-identity-dev-deploy/
├── spec.md
├── plan.md              # this file
├── research.md          # R1–R12
├── data-model.md        # deployment entities and their states
├── quickstart.md        # stage-by-stage verification
├── contracts/
│   ├── ipx-cd-values.md # what each ipx-cd change must render
│   └── prerequisites.md # P1–P4 operator steps and checks
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks (not yet)
```

### Source Code (repositories touched)

```text
ipxos-ai/svc-identity              (fix sub-issue, via ipx-fix)
├── src/db/prisma.ts               # adapter receives {schema}; search_path options
├── src/config/index.ts            # optional SENTRY_ENVIRONMENT
├── src/instrument.ts              # environment = SENTRY_ENVIRONMENT ?? ENVIRONMENT
├── tests/unit/prisma.test.ts      # adapter config (schema option, search_path)
├── tests/unit/config.test.ts      # schema validation, Sentry environment (extended)
└── tests/integration/…            # resolve-or-create on ?schema=identity

ipxos-ai/ipx-cd
├── dev-ipxosai-services/values-dev.yaml            # change 1 (stanza + infisical), change 3 (enable)
├── dev-ipxosai-services/values-dev-ops-jobs.yaml   # change 1 (catalog Job)
├── dev-ipxosai-services/values-dev-ops-run.yaml    # change 2a (arm), 2b (disarm)
├── dev-ipxosai-services/templates/authorizationpolicy.yaml   # change 1 (AUDIT block)
└── docs/services/svc-identity.md                   # change 1 (§4, §5, §8), change 3 (§1, §7.3, §10, §11, §14, §17, App. B)
```

**Structure Decision**: Four small ipx-cd PRs follow the ticket's order of changes and the runbook's
arm-then-disarm loop. Each can be reviewed and reverted on its own. The svc-identity fix is a
separate PR on its own ticket, because it is application code (Constitution III).

## Linear actions (done 2026-12-02, approved by the developer: T001–T003)

1. Assign IPX-9499 and IPX-10627 to the developer.
2. File a sub-issue of IPX-9499: "svc-identity: honour the schema in DATABASE_URL at runtime, and
   report SENTRY_ENVIRONMENT" (research R1, R2), blocking IPX-9499 change 1.
3. Post the `[Speckit] specify` and `[Speckit] plan` comments on IPX-9499, and a short pointer on
   IPX-10627 (Constitution VII). IPX-9499 is already In Progress, so its state does not change.
   IPX-10627 moves from Backlog to Todo.
4. Update the IPX-9499 description. Its "Blocked by" list gains the fix sub-issue, and the image tag
   to pin is no longer "a GHCR tag that exists" but one that includes the fix.

## Complexity Tracking

No violations.
