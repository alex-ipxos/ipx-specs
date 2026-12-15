# Tasks: Run the identity service in the dev environment

**Input**: Design documents from `specs/auth/004-svc-identity-dev-deploy/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/ipx-cd-values.md](contracts/ipx-cd-values.md),
[contracts/prerequisites.md](contracts/prerequisites.md), [quickstart.md](quickstart.md)

**Linear** (Principle VII): every task belongs to [IPX-9499](https://linear.app/ipxos-ai/issue/IPX-9499)
unless it names another ticket. [IPX-12004](https://linear.app/ipxos-ai/issue/IPX-12004) is the svc-identity fix sub-issue filed in T002.

**Tests**: required only for the svc-identity fix (Phase 2), which goes through `ipx-fix`
test-first (Principles III and IX). The deployment stages are verified by the
[quickstart.md](quickstart.md) checks named in each task.

**Organization**: a deployment's stories depend on each other in a fixed order: prepare, migrate,
enable, then observe. So the phases follow execution order rather than strict priority order.
ipx-cd change 1 is one PR that holds tasks from US3, US4 and US5, each labelled with the story it
serves.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files or systems, no dependency on an unfinished task)
- **[Story]**: the user story from spec.md (US1–US5)
- **HELD**: merges a PR or changes Linear. It does not start until the developer explicitly approves
- **LIVE**: changes a shared dev platform (Auth0, Postgres, Infisical, Sentry, the cluster through
  Argo). It needs the developer's approval first, and can be **delegated** to someone with access.
  The delegate's name and the date go on the ticket, and the developer verifies the result (FR-021)

## Rules for every task

- Paths: `ipx-cd/…` means the worktree `ipx-specs/repos/ipx-cd-9499`, and `svc-identity/…` means
  `ipx-specs/repos/svc-identity-9499`. Spec paths are relative to `ipx-specs`.
- One ipx-cd branch per change, each cut from the **current** `origin/main`:
  `feat/ipx-9499-svc-identity-declare`, `feat/ipx-9499-svc-identity-migrate-arm`,
  `feat/ipx-9499-svc-identity-migrate-disarm`, `feat/ipx-9499-svc-identity-enable`.
- Before every ipx-cd PR is marked ready: run the [quickstart.md](quickstart.md) §3 render and diff
  of both chains against `origin/main`. Every changed resource must be named `svc-identity*`,
  `infisical-svc-identity` or `job-migrate-identity*`. Paste the diff summary into the PR body.
- Never write `DATABASE_URL`, `IDENTITY_ISSUER`, `IDENTITY_AUDIENCE`, a password or a token into any
  repository, PR, Linear comment or log you paste.
- After each phase, post a Linear comment starting `**[Speckit] implement — <phase> — <date>**`
  (Principle VII). It is HELD until Linear posting is approved.

---

## Phase 1: Setup

**Purpose**: Linear housekeeping and workspaces.

- [x] T001 HELD Assign IPX-9499 and IPX-10627 to the developer in Linear. Move IPX-10627 from Backlog
  to Todo, and leave IPX-9499 In Progress (Principle VII)
- [x] T002 HELD File a Linear sub-issue of IPX-9499 in project "TRU.IAM · Identity and Access",
  assigned to the developer. Title: "svc-identity: honour the schema in DATABASE_URL at runtime, and
  report SENTRY_ENVIRONMENT". The description quotes research.md R1 and R2, and the acceptance is:
  (1) with `?schema=identity`, model and raw queries hit `identity.*`; (2) without a schema,
  behaviour is unchanged; (3) Sentry environment = `SENTRY_ENVIRONMENT ?? ENVIRONMENT`. Add the
  relation "blocks IPX-9499". This sub-issue is **IPX-12004**
- [x] T003 HELD Post the `[Speckit] specify + plan — 2026-12-02` comment on IPX-9499. It names the
  branch `004-svc-identity-dev-deploy`, the spec folder, the takeover from Graeme, the blockers in
  scope, the R1 defect and the delivery order from plan.md. Post a short pointer comment on
  IPX-10627 that links `contracts/prerequisites.md`. Update the IPX-9499 description: add IPX-12004 to
  "Blocked by", and change Done-when 1 to "from a GHCR tag that includes IPX-12004"
- [x] T004 [P] Create the ipx-cd worktree:
  `git -C repos/ipx-cd worktree add ../ipx-cd-9499 origin/main` (detached; each change branches
  from there). Confirm that `/repos/` is gitignored in ipx-specs
- [x] T005 [P] Create the svc-identity worktree:
  `git -C repos/svc-identity-t066 worktree add ../svc-identity-9499 origin/main`, then `npm ci`.
  Confirm the local sequence passes (`cp .env.example .env`, `npm run db:up`, `npm run db:migrate`,
  `npm run dev`, and `GET /health` returns 200)
- [x] T006 [P] Create a baseline render worktree for the diffs:
  `git -C repos/ipx-cd worktree add /tmp/cd-main origin/main`. Render both chains there once
  (quickstart §3) and keep `/tmp/old-WL.yaml` and `/tmp/old-OPS.yaml`. Refresh it whenever
  `origin/main` moves before a PR

---

## Phase 2: Foundational — the svc-identity runtime schema fix (IPX-12004)

**Purpose**: research R1 and R2. **This blocks change 1**, because the image pinned in change 1 must
include it.

**Principle II**: research R1/R2 and the contents of T009–T013 are *proposed input* to IPX-12004's
`ipx-discuss` (T007), not decisions. If discuss, grill-requirement or the accepted implementation plan
decide otherwise, they win: update T009–T013 to match before the RED commit.

Every task in this phase belongs to IPX-12004 (Principle VII).

Run every `ipx-*` turn from `repos/svc-identity-9499`. Register the governance pointer for IPX-12004
there first.

- [x] T007 (IPX-12004) Run `ipx-discuss` for IPX-12004 (Principle II). The input is research.md R1 and R2 and
  svc-crm-factory's `src/db/prismaPgAdapter.ts`. Record the decisions:
  - an allow-list identifier regex `^[A-Za-z_][A-Za-z0-9_]{0,62}$`, with any other schema value
    rejected at config parse (a `ConfigError` naming `DATABASE_URL`, never its value);
  - `search_path` is set to `"<schema>",public`;
  - there are no pool-tuning changes.

  Then run `ipx-grill-requirement`, `ipx-readiness` and `ipx-implementation-plan` as the lane
  requires. Before T008, reconcile T009–T013 with the discuss and implementation-plan output, and
  edit them here if anything changed
- [x] T008 (IPX-12004) `ipx-branch` for IPX-12004 in `svc-identity/` (it opens the draft PR). Done: branch `feat/ipx-12004-honour-db-schema`, draft PR ipxos-ai/svc-identity#5
- [x] T009 [P] (IPX-12004) RED via `ipx-fix`: unit tests in `svc-identity/tests/unit/prisma.test.ts` (flat
  layout, like the existing `tests/unit/*.test.ts`). Assert that
  `buildPgConfig('postgresql://u:p@h:5432/d?schema=identity')` returns
  `options: '-c search_path="identity",public'` and `schema: 'identity'`, and that the adapter is
  constructed with `{ schema: 'identity' }`. Assert that a URL without `schema` yields no `options`
  and no schema. `buildPgConfig` does **not** validate: it receives a URL that config has already
  accepted (see T010)
- [x] T010 [P] (IPX-12004) RED via `ipx-fix`: extend `svc-identity/tests/unit/config.test.ts`. Config is the
  single validator of the schema (Principle IX). Assert that:
  - `?schema=identity` is accepted;
  - a schema not matching `^[A-Za-z_][A-Za-z0-9_]{0,62}$` (for example `bad-name`), or a duplicated
    `schema`, raises a `ConfigError` naming `DATABASE_URL`, and the message never contains the URL;
  - `SENTRY_ENVIRONMENT` is optional (an empty value counts as unset);
  - the resolved Sentry environment (a pure `Config` field, for example `sentryEnvironment`) is
    `SENTRY_ENVIRONMENT` when set and `ENVIRONMENT` otherwise.

  There is no `instrument.test.ts`: `instrument.ts` only reads `config.sentryEnvironment`
- [x] T011 (IPX-12004) RED via `ipx-fix`: integration test
  `svc-identity/tests/integration/schema-qualified.test.ts` against the Compose Postgres. It creates
  schema `identity_it`, runs `prisma migrate deploy` with `?schema=identity_it`, then runs the
  resolve-or-create flow (first call 201, second 200, same `userId`) through the app with that URL.
  Assert the rows are in `identity_it.platform_user` and that `public.platform_user` does not exist.
  It drops the schema afterwards. Name the test `AC-1:` per IPX-12004's acceptance
- [x] T012 (IPX-12004) GREEN via `ipx-fix`: implement `buildPgConfig`, `extractSchema` and
  `createPrismaClient` in `svc-identity/src/db/prisma.ts`, keeping `connectionTimeoutMillis: 3000`.
  Validate the schema in `svc-identity/src/config/index.ts` (the only reader of `process.env`, and
  the only validator). Add `SENTRY_ENVIRONMENT` to the zod schema and a resolved
  `sentryEnvironment` to the `Config` type, and have `svc-identity/src/instrument.ts` pass
  `environment: config.sentryEnvironment`. T009–T011 must pass, and so must `npm test`,
  `npm run test:integration`, `lint`, `typecheck`, `knip` and coverage of at least 70%
- [x] T013 [P] (IPX-12004) Via `ipx-fix`: document `SENTRY_ENVIRONMENT` and the `?schema=` behaviour in
  `svc-identity/.env.example` (commented, local value unchanged), `svc-identity/README.md` and
  `svc-identity/docs/observability/ipx-9499-observability.md` (the Sentry `environment` row)
- [x] T014 (IPX-12004) Run `ipx-pre-audit`, `ipx-audit`, `ipx-verify-qa` (quickstart §1 locally) and
  `ipx-verify-gov` for IPX-12004, then `ipx-pr` (promote the PR to ready)
- [x] T015 HELD (IPX-12004) `ipx-merge` IPX-12004 after the developer approves. The merge publishes the image and
  deploys nothing
  - T009–T014 landed on `feat/ipx-12004-honour-db-schema` (RED `9097416`, GREEN `62da5aa`/`83630f0`,
    docs `011b916`, whitespace fix `928dfbe`/`0b1e8e8`, verify-gov signed `a775dfd`); all PR checks green.
    The developer merged ipxos-ai/svc-identity#5 on 2026-12-09 as `2527751`
- [x] T016 (IPX-12004) Record the published tag: after the merge,
  `gh api orgs/ipxos-ai/packages/container/svc-identity/versions --jq '.[0].metadata.container.tags'`
  must include the merge commit's short SHA. Write it into plan.md "Summary" as `<tag>` =
  `<short-sha>`
  - Done 2026-12-09: GHCR tags `2527751`, `latest`, `main` (created 19:40 UTC); `<tag>` = `2527751`

**Checkpoint**: an image exists that serves correctly with `?schema=identity`.

---

## Phase 3: User Story 1 — The shared dev platforms are ready (Priority: P1)

**Goal**: P1–P4 in [contracts/prerequisites.md](contracts/prerequisites.md) are done and verified
(FR-017–FR-021, SC-008).

**Independent test**: every "Check" block in prerequisites.md P1–P4 passes and is recorded on its
ticket.

This phase can run alongside Phase 2.

- [ ] T017 [P] [US1] LIVE (IPX-9497) Complete spec 001's dev tasks for the `ipx-platform-dev` tenant, as
  written in `specs/auth/001-ops-auth0-tenants/tasks.md`: T006, T007, T008, T009, T010, T011 and T012.
  Tick them there, not here. Then run spec 001's verification checklist
  - 2026-12-09: dev runs on the interim sandbox sign-in route (contracts/prerequisites.md P1) until
    platform adds the Google redirect URI. That is enough for T022 and the T044 smoke sign-in; T017
    itself closes only after the swap to the Workspace route
  (`specs/auth/001-ops-auth0-tenants/quickstart.md`) against `ipx-platform-dev` only, and record the result on
  IPX-9497 (FR-020). Every item must pass before T022. Spec 001's own T015 (an independent run
  against both tenants) is still owed on IPX-9497 and is not done here
- [x] T018 [US1] Find the shared app database that the dev factory services use. Read a sibling's
  database name (for example `svc-crm-factory-secrets`) with
  `kubectl -n dev-ipxosai get secret svc-crm-factory-secrets -o jsonpath='{.data.DATABASE_URL}' | base64 -d | sed -E 's#//[^@]*@#//***@#'`.
  This masks the credentials; never print them. Note the host, database and `sslmode` for T019
  and T021
- [x] T019 [US1] LIVE (IPX-10627) As a Postgres admin on `devcore-ipxosai-postgresql`, in the
  database from T018, run the prerequisites.md P2 SQL: schema `identity`, role `svc_identity_app`
  with a generated password of at least 32 characters (kept only for T021), and the grants. Compare
  with an existing factory role's grants (`\dp`, `\dn+`) and match them. Record any difference on
  IPX-10627
- [ ] T020 [US1] Verify P2 as `svc_identity_app`:
  - `SELECT 1` succeeds;
  - creating and dropping a probe table in `identity` succeeds;
  - every other schema listed by `\dn` refuses access;
  - creating a table in `public` fails.

  Record the result (no credentials) on IPX-10627
  - Deferred 2026-12-09 (developer decision): no dev-cluster access or `psql` locally. The script
    `repos/t020-verify-svc-identity-role.sh` is ready for whoever has access. T037's migration
    proves the role can create in `identity`; only T020 proves it cannot reach other schemas.
    Must run before T043 (switch-on)
  - 2026-12-10 (developer decision, option A): no kubectl either, so T020 runs as an ops inspect Job
    read in Argo instead of `psql`: `job-inspect-identity-role` (svc-identity image,
    `svc-identity-secrets`), same checks plus no role attributes, no readable `public` tables and
    T037's `_prisma_migrations` row. Tested on local Postgres 16 (pass case exit 0; over-granted
    case 3 FAIL, exit 1). Catalog + arm `20261210-9499b`: ipxos-ai/ipx-cd#2756. Disarm follows
  - 2026-12-10: #2756 merged as `4c576344`. Run `20261210-9499b` **failed, 26 checks**: the
    `svc-identity-secrets` `DATABASE_URL` connects as `carrier_insure_owner`, not `svc_identity_app`
    (`rolcreatedb`, CREATE and SELECT in `public` with 23 readable tables, USAGE and CREATE on all 22
    other schemas). `svc_identity_app` itself is still untested. Disarm PR: ipxos-ai/ipx-cd#2758,
    merged as `ec22682d` by the developer.
    **Blocks T043.** The migration ran as `carrier_insure_owner`
    too, so the `identity` objects are owned by it
  - 2026-12-10 (developer decision): interim credential, like T017's sign-in route
    (contracts/prerequisites.md P2). Argo has no pod terminal, so a Postgres superuser runs
    `handoff/svc-identity-app-role.sql` (tested on local PG16: idempotent, refuses non-superusers,
    the role check passes afterwards), then Infisical is switched and the Job re-run. T043 may go
    ahead on `carrier_insure_owner` with the developer's approval; T020 closes only after the swap
- [x] T021 [US1] LIVE (IPX-10627) In Infisical, create the folder `/svc-identity` in the shared
  project, environment `dev`, with `DATABASE_URL` in the form
  `postgresql://svc_identity_app:<pw>@<host>:5432/<db>?sslmode=<as T018>&schema=identity`. It must
  have exactly one `schema=identity`. Confirm that the universal-auth identity used by the
  dev-ipxosai `InfisicalSecret`s can read the folder (same scope as `/svc-crm-factory`)
- [x] T022 [US1] LIVE (IPX-9497 T014, dev part) Add `IDENTITY_ISSUER` and `IDENTITY_AUDIENCE` to
  Infisical `/svc-identity` (dev):
  - `IDENTITY_ISSUER` is the `issuer` from the ipx-platform-dev tenant's
    `/.well-known/openid-configuration`, byte-exact, ending in `/`;
  - `IDENTITY_AUDIENCE` is `svc-identity`.

  Depends on T017 and T021
- [ ] T023 [US1] Verify P3. The folder lists exactly `DATABASE_URL`, `IDENTITY_ISSUER` and
  `IDENTITY_AUDIENCE`. The stored issuer equals the published issuer (compare with `cmp`, never
  print the URL with its password). The `DATABASE_URL` query has exactly one `schema`, equal to
  `identity`. Record on IPX-10627 and IPX-9497
  - 2026-12-09, developer-checked in the Infisical UI (vault.ipxos.dev, project `2ba169be-…`, dev):
    the role `svc_identity_app` and schema `identity` exist on `devcore-ipxosai-postgresql`
    (T018/T019 done outside this session; grants not yet verified, that is T020). `/svc-identity`
    holds exactly `DATABASE_URL`, `IDENTITY_AUDIENCE`, `IDENTITY_ISSUER`. `IDENTITY_ISSUER` is
    `https://ipx-platform-dev.jp.auth0.com/` (matches the discovery issuer by eye, not yet by `cmp`),
    `IDENTITY_AUDIENCE` is `svc-identity`, and `DATABASE_URL` uses `svc_identity_app`, the cluster
    Postgres host on 5432 and exactly one `schema=identity`. Every machine identity on the project
    has a built-in project-wide role (the cluster's is likely `k8s-insuranceos`, Admin), so the
    `InfisicalSecret` can read the folder. T023 stays open for the byte-exact issuer check (done
    for real by quickstart §4 and the pod start) and the Linear records
  - 2026-12-10 correction: the T020 inspect Job shows the synced `DATABASE_URL` user is
    `carrier_insure_owner`, not `svc_identity_app` as noted above. P3 fails until the URL is replaced
    (interim, see T020 and contracts/prerequisites.md P2)
  - 2026-12-10 correction: the T022 values were stored under swapped keys (see T043); the by-eye
    check read the values but not which key held each
- [x] T024 [P] [US1] LIVE (IPX-10627) Create the Sentry project `svc-identity` (platform Node) with
  the same team and alert defaults as the sibling dev projects. Record its DSN on IPX-9499 (P4)
  - 2026-12-09: the developer confirmed the project exists; its DSN is already in ipx-cd
    `values-dev.yaml` (T027). Recording the DSN on IPX-9499 goes with the T025 evidence comment
- [x] T025 [US1] Gate review. Confirm that T017–T024 are done and recorded, and that every delegated
  step names who did it and when. Then post the evidence comment on IPX-10627 (HELD), with the
  checks from T020, T023 and T024 and no credentials. Do **not** move IPX-10627 to Done: Principle
  VII leaves Done to the governance turns or the developer, who moves it by hand
  - 2026-12-09: gate passed by the developer with exceptions T017 (interim sign-in route), T020
    (deferred, required before T043) and T023 (issuer compared by eye). Evidence posted on
    IPX-10627 (comment 5ac08155); IPX-10627 left in Todo

**Checkpoint**: change 1 can merge without risk to shared dev.

---

## Phase 4: ipx-cd change 1 — declared, disabled (US3, US4, US5)

**Goal**: one PR on `feat/ipx-9499-svc-identity-declare` that renders exactly
[contracts/ipx-cd-values.md](contracts/ipx-cd-values.md) "Change 1". Depends on T016 (tag) and T024
(DSN). It merges only after T025.

- [x] T026 [US5] In `ipx-cd/dev-ipxosai-services/values-dev.yaml` under `infisicalSecrets`, add
  `infisical-svc-identity` with `secretsPath: /svc-identity`, `envSlug: dev` and
  `k8sSecretName: svc-identity-secrets`, placed after `infisical-svc-crm-factory`
- [x] T027 [US5] In `ipx-cd/dev-ipxosai-services/values-dev.yaml` under `services`, add
  `svc-identity` exactly as in contracts/ipx-cd-values.md:
  - `enabled: false`, with a comment citing IPX-9499 and ADR-0002 decision 1;
  - `image.repository: svc-identity` and `image.tag: "<tag from T016>"`;
  - port 4024 ClusterIP and `virtualService.enabled: false`;
  - env `ENVIRONMENT: development`, `PORT: "4024"`, `LOG_LEVEL: info`,
    `SENTRY_DSN: "<DSN from T024>"` and `SENTRY_ENVIRONMENT: ipx-dev`;
  - `envFrom` of `svc-identity-secrets`;
  - requests `100m`/`256Mi` and limits `1`/`512Mi`;
  - liveness `/health` (30/15/5/5) and readiness `/ready` (15/10/5/5).

  No `IDENTITY_*`, `DATABASE_URL` or `JWT_*` keys
- [x] T028 [US3] In `ipx-cd/dev-ipxosai-services/values-dev-ops-jobs.yaml`, add `job-migrate-identity`
  directly after `job-migrate-crm-factory`, copied from it, with these changes:
  - `enabled: false` and `runId: "20261202-000"` (placeholder; the run overlay sets the real one);
  - `imageRef: svc-identity` and `envFrom` of `svc-identity-secrets`;
  - the guard compares against `'identity'`, and its error reads
    `DATABASE_URL must contain exactly one schema=identity query parameter`;
  - the breadcrumb is `DATABASE_PREFLIGHT connectivity=ok schema=identity`.

  Keep `backoffLimit: 1`, `activeDeadlineSeconds: 600`, `shutdownIstioProxyOnExit: true`, the
  `holdApplicationUntilProxyStarts` annotation, `command: ["sh", "-c"]` with one script argument,
  and requests `100m`/`256Mi`, limits `1`/`512Mi`
- [x] T029 [P] [US4] In `ipx-cd/dev-ipxosai-services/templates/authorizationpolicy.yaml`, before the
  `rabbitmq` block, add the `svc-identity-ingress` policy from contracts/ipx-cd-values.md:
  `action: AUDIT`, selector `app: svc-identity`, one principal
  `cluster.local/ns/{{ $ns }}/sa/web-ipx-ops`, no gateway principal. Add a comment citing ADR-0002
  decision 4 and IPX-10628
  - T028 and T029 are `d9295895`, and T026 plus T027 with the Sentry DSN are `281d9b26`, on local
    ipx-cd branch `feat/ipx-9499-svc-identity-declare` (not pushed, rebased on origin/main `6ade34b0`).
    The workload render adds only `InfisicalSecret/infisical-svc-identity` and
    `AuthorizationPolicy/svc-identity-ingress`; the ops chain is unchanged. T027 stays open until the
    placeholder `image.tag: "TBD-IPX-12004"` is replaced with the T016 tag, which must happen before push
  - 2026-12-09: tag pinned to `2527751` (ipx-cd `ff216caf`); branch rebased on origin/main
    `6b672dc6` (commits now `24d7021d`, `044bfd30`, `69c55bd7`, `ff216caf`). T031 render against
    `6b672dc6`: workload adds only `InfisicalSecret/infisical-svc-identity` and
    `AuthorizationPolicy/svc-identity-ingress`, no svc-identity Deployment, VirtualService, Gateway
    or HTTPRoute; ops chain unchanged; tag present in GHCR
- [x] T030 [P] [US5] In `ipx-cd/docs/services/svc-identity.md`, update these sections:
  - §4: image `<tag>`, which includes IPX-12004;
  - §5: the `web-ipx-ops` principal, AUDIT, added by this change;
  - §8.1 and §8.2: the values env and the Infisical `/svc-identity` keys, plus a `SENTRY_ENVIRONMENT`
    row (optional; Sentry environment = `SENTRY_ENVIRONMENT ?? ENVIRONMENT`) and the rule that
    `DATABASE_URL`'s `schema` must match `^[A-Za-z_][A-Za-z0-9_]{0,62}$` and is honoured at runtime
    (IPX-12004). This edit was deferred here from IPX-12004's design validation, so that task opens
    no separate ipx-cd doc PR

  Set "Last LLD review" to 2026-12-02 and name the developer as owner in §1
- [x] T031 [US5] Render and diff both chains (quickstart §3). Workload: exactly
  `+InfisicalSecret/infisical-svc-identity` and `+AuthorizationPolicy/svc-identity-ingress`, with no
  Deployment. Ops: no change. Confirm that `<tag>` exists in GHCR. Confirm that no `VirtualService`, `Gateway`
  or `HTTPRoute` for svc-identity is rendered (FR-002). Any other difference blocks the PR
- [x] T032 [US5] Local refusal checks (FR-005, FR-007, SC-007), following quickstart §2:
  - run the `<tag>` image twice, once without `DATABASE_URL` and once without `IDENTITY_ISSUER`.
    Expect a non-zero exit, the key named and no value printed;
  - run the rendered `job-migrate-identity` script in the image against the svc-identity Compose
    Postgres with `?schema=public`, with no schema, and with a duplicate `schema`. Expect exit 1
    before any `prisma` call, and no `_prisma_migrations` table.

  Record the outputs (redacted) in the PR body
  - Rehearsed 2026-12-04 on an image built locally from svc-identity `f4692ee`: every refusal exits 1
    naming the key and printing no value; the Job guard refuses all three URLs before any `prisma`
    call and creates no `_prisma_migrations`. Rerun on the published tag before T033
  - Rerun 2026-12-09 on the published `ghcr.io/ipxos-ai/svc-identity:2527751` (amd64 only; run
    under `--platform linux/amd64`). No `DATABASE_URL`: exit 1, `ConfigError: … DATABASE_URL is
    missing or invalid [DATABASE_URL]`. No `IDENTITY_ISSUER`: exit 1, `… IDENTITY_ISSUER is missing
    or invalid [IDENTITY_ISSUER]`, no password or host in the output. The rendered
    `job-migrate-identity` script (image `2527751`) with `?schema=public`, no schema, and
    `?schema=identity&schema=identity`: each exit 1 with `DATABASE_URL must contain exactly one
    schema=identity query parameter`, no `DATABASE_PREFLIGHT` line (no `prisma` call), nothing
    leaked. The local Compose DB already had a `public._prisma_migrations` from earlier local runs;
    the set of `_prisma_migrations` tables was the same before and after
- [x] T033 [US5] Commit, push `feat/ipx-9499-svc-identity-declare` and open the PR on
  `ipxos-ai/ipx-cd`, titled "feat(dev): declare svc-identity (disabled), secrets, migrate Job and
  AUDIT policy (IPX-9499)". The body has the render diff summary, the T032 results, the gate
  evidence from T025, and "Refs IPX-9499"
  - 2026-12-09: pushed (rebased on origin/main `b536c1a7`, re-rendered with the same result) and
    opened as ipxos-ai/ipx-cd#2723
  - First CI run failed `Helm validation` (`check-no-comments.sh`: the ops Job values allow no `#`;
    the `job-migrate-identity` comment). Fixed in `15c59ddb`; all checks green at that head
- [x] T034 [US5] HELD Merge change 1 after the developer approves (T025 must be done). Then
  quickstart §4: Argo `dev-ipxosai` Synced/Healthy, the `svc-identity-secrets` keys are exactly the
  three, and no other app changed health (SC-006)
  - 2026-12-10: developer approved; ipx-cd#2723 squash-merged as `aa4bbade` (15:40 UTC, gate: 0
    unresolved threads, checks green at `15c59ddb`). Developer-checked in Argo: `dev-ipxosai`
    already on a later commit, `svc-identity-secrets` exists, no svc-identity Deployment. Not
    separately confirmed: the exact three-key list (proved for real at pod start, T043) and SC-006
    health of other apps

**Checkpoint**: the secret is synced and the Job is catalogued. Nothing is running yet.

---

## Phase 5: User Story 3 — The data store is prepared (Priority: P1)

**Goal**: `job-migrate-identity` exits 0 and is disarmed (FR-006–FR-008, SC-003).

**Independent test**: quickstart §5. Exactly one finished row,
`20261105090000_init_platform_user_identity_link`, and no Job left behind.

- [x] T035 [US3] On a fresh branch `feat/ipx-9499-svc-identity-migrate-arm` from `origin/main`,
  add to `ipx-cd/dev-ipxosai-services/values-dev-ops-run.yaml`:
  `job-migrate-identity: {enabled: true, runId: "<YYYYMMDD>-9499"}`, with no history comment
  (ipx-cd `CLAUDE.md`: comments stay durable; the run record goes on IPX-9499 and in the PR). Leave every other entry unchanged. Render the ops chain: it
  shows exactly one `+Job/job-migrate-identity-<runId>`, and no other Job is enabled. The values
  must not set `services.svc-identity.enabled: true`
  - 2026-12-10: runId `20261210-9499`, branch from origin/main `4da585ea`. Render: origin/main 0
    Jobs; branch adds only `Job/job-migrate-identity-20261210-9499` (image `2527751`, env from
    `svc-identity-secrets`); no svc-identity Deployment
- [x] T036 [US3] Open the change 2a PR, titled "chore(dev-ops): run job-migrate-identity <runId>
  (IPX-9499)", with the render evidence
  - 2026-12-10: opened as ipxos-ai/ipx-cd#2752, titled "ops(dev): arm job-migrate-identity run
    20261210-9499 (IPX-9499)" to match ipx-cd's arm/disarm PR convention (#2749, #2750)
- [x] T037 [US3] HELD LIVE Merge change 2a after the developer approves. Then sync `dev-ipxosai-ops`
  and follow quickstart §5:
  - the log shows `DATABASE_PREFLIGHT connectivity=ok schema=identity`, the migration applied and
    exit 0, and the Job is `Succeeded` in Argo (confirm in Argo itself, because Cloudflare Access
    may hide it);
  - as `svc_identity_app`, `identity._prisma_migrations` has exactly one row, with `finished_at`
    set and `rolled_back_at` null.

  If it fails or the result is unclear: stop, follow runbook R1, and re-arm only with a new runId
  - 2026-12-10: developer approved; ipx-cd#2752 squash-merged as `27cb1cdd` (16:06 UTC, CI green,
    0 unresolved threads). Job log (developer, from Argo `dev-ipxosai-ops`): preflight ok, schema
    `identity` on `devcore-ipxosai-postgresql` db `carrier_insure`, `20261105090000_init_platform_user_identity_link`
    applied. Developer confirmed the Job `Succeeded` in Argo. Still open: the `_prisma_migrations`
    row check as `svc_identity_app` (needs DB access, like T020)
  - 2026-12-10: row check done by the T020 inspect Job (as `carrier_insure_owner`, see T020): exactly one
    row, `20261105090000_init_platform_user_identity_link`, finished, not rolled back
- [x] T038 [US3] On a fresh branch `feat/ipx-9499-svc-identity-migrate-disarm`, set
  `job-migrate-identity.enabled: false` in `ipx-cd/dev-ipxosai-services/values-dev-ops-run.yaml`,
  keeping the runId. Record the result (runId, exit 0, Argo Healthy at <sha>) on IPX-9499 and in the
  PR body, not as a values comment (ipx-cd `CLAUDE.md`). Render the ops chain: the Job is gone. Open the PR
  - 2026-12-10: render 1 Job -> 0; opened as ipxos-ai/ipx-cd#2754 with the run result in the body
- [x] T039 [US3] HELD Merge change 2b after the developer approves. Confirm in Argo that no
  `job-migrate-identity-*` Job remains
  - 2026-12-10: developer approved; ipx-cd#2754 squash-merged as `43b7256b` (16:18 UTC, CI green, 0
    unresolved threads). `job-migrate-identity` is `enabled: false` on main. Developer confirmed in
    Argo `dev-ipxosai-ops` after sync: no `job-migrate-identity-*` Job remains

**Checkpoint**: the schema is in place and nothing is armed.

---

## Phase 6: User Story 2 — The Ops Portal in dev gets a platform user (Priority: P1) 🎯 MVP

**Goal**: svc-identity runs and serves the smoke sign-in (FR-001, FR-009, FR-015, SC-001, SC-002).

**Independent test**: quickstart §6. A `201` then a `200` with the same `userId`, from the
`web-ipx-ops` pod.

- [x] T040 [US2] On a fresh branch `feat/ipx-9499-svc-identity-enable`, set
  `services.svc-identity.enabled: true` in `ipx-cd/dev-ipxosai-services/values-dev.yaml`. Keep the
  stanza comment durable (what gates enabling, not when it happened, per ipx-cd `CLAUDE.md`); the
  enable evidence goes in the PR body and on IPX-9499. Re-check that `<tag>` is
  unchanged and still in GHCR
  - 2026-12-10: branch from origin/main; only `enabled: false` -> `true` in the stanza (comment
    unchanged, already durable). `2527751` is in GHCR (also `latest`/`main`)
- [x] T041 [P] [US2] Bring `ipx-cd/docs/services/svc-identity.md` to the deployed state:
  - §1: environments are dev (deployed);
  - §7.3: the migration ran as `<runId>`;
  - §10: probes as deployed;
  - §11: Sentry project and environment `ipx-dev`;
  - §14: R68 network half in AUDIT;
  - §17: rollback, per research R12 (revert the enable change; the schema, rows and Orphan Secret
    stay; image rollback only to a schema-compatible tag, otherwise switch off);
  - Appendix B: remove the resolved owner, Sentry and deployment items, and keep golden signals
    (§11.2) and the security reviewer open.
  - 2026-12-10: done, plus the interim `carrier_insure_owner` credential in §7.1, §8.2 and new
    Appendix B11; B10 removed, B7 is the security reviewer only, B2 is metrics only
- [x] T042 [US2] Render and diff the workload chain. The only additions are `Deployment`, `Service`
  and `ServiceAccount` `svc-identity` (plus any PodDisruptionBudget or ServiceMonitor the chart
  defaults emit for it, which must be named `svc-identity`). Confirm that readiness is `/ready` and
  liveness `/health` in the rendered Deployment (Done-when 7), and that no `VirtualService`,
  `Gateway` or `HTTPRoute` for svc-identity is rendered (FR-002). Open the change 3 PR, titled
  "feat(dev): enable svc-identity (IPX-9499)"
  - 2026-12-10: render adds exactly `Deployment`, `Service`, `ServiceAccount` `svc-identity`;
    nothing else changed; probes `/ready` and `/health`; no routing. Opened as ipxos-ai/ipx-cd#2759
- [ ] T043 [US2] HELD LIVE Merge change 3 after the developer approves. Then quickstart §6: the pod
  is `1/1` Ready, Argo `dev-ipxosai` is Synced/Healthy, `/ready` returns 200 from the `web-ipx-ops`
  pod, and no other app changed health (SC-006). FR-013: in the Sentry project `svc-identity`, check
  that the service's events arrive with `environment = ipx-dev` and `release = <tag>`. If no event has
  arrived naturally, send one test event from the pod
  (`node -e "import('@sentry/node').then(S=>{S.init({dsn:process.env.SENTRY_DSN,environment:'ipx-dev'});S.captureMessage('svc-identity dev deploy check');return S.flush(5000)})"`),
  and record the event ID on IPX-9499. This proves the DSN and network path. The environment tag
  that the service itself sets is proven by IPX-12004's unit test
  - 2026-12-10: developer approved and merged ipx-cd#2759 as `2be04ca0` (16:56 UTC; all checks green,
    Helm validation included). Runs on the interim `carrier_insure_owner` credential (T020).
    Post-merge: the pod crash-loops at boot with `ConfigError: IDENTITY_ISSUER is missing or invalid`.
    `DATABASE_URL` passed, so the Secret syncs; the schema step rejects only a missing, empty,
    quoted or slash-less issuer (checked against the `2527751` validator; whitespace passes it). P3's
    issuer check (T023) was by eye, never byte-exact
  - Cause (developer, Infisical UI): `IDENTITY_ISSUER` and `IDENTITY_AUDIENCE` values were swapped in
    `/svc-identity` dev (issuer held `svc-identity`, audience held the issuer URL). Fix: swap them
    back and wait for resync (the developer cannot delete or restart pods; the CrashLoopBackOff
    restart picked up the fixed Secret). Pod `svc-identity-7b58f7b877-j8989` logged
    `svc-identity started` (port 4024, environment development) and kubelet `GET /ready` 200 (585 ms).
    Argo: the Deployment went Healthy (green) after the rollout status caught up; the ReplicaSet is
    Healthy with 1 pod. Still to do: `/ready` from `web-ipx-ops` (no kubectl; covered by the IPX-9500
    sign-in, see T044), the Sentry environment check, and SC-006 for the other apps
- [ ] T044 [US2] Smoke sign-in (quickstart §6). Get an ipx-platform-dev access token for
  `aud=svc-identity` locally (spec 001 quickstart step 6; never paste it anywhere). From the
  `web-ipx-ops` pod, call `POST http://svc-identity:4024/v1/users/me` twice, timing each call.
  Expect `201 created:true` in under 3.5 s, then `200` with the same `userId` and `created:false` in
  under 0.5 s. Record the status codes, timings and the `userId` (a platform ID, which may be
  logged) on IPX-9499
  - Deferred 2026-12-10 (developer decision): no kubectl, so no exec into `web-ipx-ops`. The smoke
    runs end to end through the dev Ops Portal sign-in once IPX-9500 is deployed in dev: the first
    sign-in must create the platform user (`201`), the second must find it (`200`, same `userId`).
    The two latency targets are read from the svc-identity request logs in Argo (`responseTime`)

**Checkpoint**: MVP. ipx-ops in dev can resolve an operator to a platform user (unblocks IPX-9500 in
dev).

---

## Phase 7: User Story 4 — Unexpected callers are visible (Priority: P2)

**Goal**: the AUDIT policy behaves as specified (FR-010, SC-004).

**Independent test**: quickstart §7.

- [ ] T045 [US4] Read-only: `kubectl get ns dev-ipxosai --show-labels`, to find out whether the
  namespace runs ambient (ztunnel) or sidecar (research R7). Pick the log source to match: the
  ztunnel DaemonSet logs in `istio-system`, or the Envoy access log of the svc-identity pod. Check
  that `kubectl -n dev-ipxosai get authorizationpolicy svc-identity-ingress -o yaml` shows
  `action: AUDIT` and the single `web-ipx-ops` principal
  - Deferred 2026-12-10: the policy content (AUDIT, the single `web-ipx-ops` principal) is proved
    only in the render (T029, T031), not live. Follow-up 3 below
- [ ] T046 [US4] After T044's smoke calls, search the chosen log for svc-identity entries in the
  last 15 minutes. Expect no AUDIT denial whose source is `sa/web-ipx-ops`. If there is one, the
  principal is wrong: fix it in a new ipx-cd PR before anything else
  - Deferred 2026-12-10 (developer decision): needs dev-cluster log or kubectl access, which nobody
    on this task has. Follow-up 3 below
- [ ] T047 [US4] From one other workload (`kubectl -n dev-ipxosai exec deploy/svc-ref -- node -e
  "fetch('http://svc-identity:4024/v1/users/me',{method:'POST'}).then(r=>console.log(r.status))"`),
  expect `401`, and exactly one AUDIT denial naming `cluster.local/ns/dev-ipxosai/sa/svc-ref`.
  Record both on IPX-9499 and comment on IPX-10628 that the audit window has started
  - Deferred 2026-12-10 (developer decision): needs dev-cluster log or kubectl access, which nobody
    on this task has. Follow-up 3 below

---

## Phase 8: Polish and close-out (US5 and cross-cutting)

- [x] T048 [US5] Rollback dry run on paper. Walk LLD §17 against the merged commits: name the enable
  commit to revert, and confirm the revert render removes only the `Deployment`, `Service` and
  `ServiceAccount` `svc-identity`. Record this on IPX-9499 (Done-when 10). Nothing is reverted
  - 2026-12-10: the enable commit is ipx-cd `2be04ca0` (#2759). `git revert --no-commit 2be04ca0` on
    origin/main applies cleanly; its workload render removes exactly `Deployment`, `Service` and
    `ServiceAccount` `svc-identity`, adds and changes nothing. That revert also reverts the LLD;
    switching off by `enabled: false` alone keeps it. Nothing was reverted. Linear record goes with T051
- [x] T049 [P] Confirm `ipx-cd/dev-ipxosai-services/values-dev-ops-run.yaml` on `origin/main` has
  no `job-migrate-identity` with `enabled: true`, and that Argo shows no leftover Job
  - 2026-12-10: on origin/main both `job-migrate-identity` (`20261210-9499`) and
    `job-inspect-identity-role` (`20261210-9499b`) are `enabled: false`, in the catalog and the run
    overlay. Argo: the developer saw the migrate Job pruned (T039); the inspect Job's prune after
    #2758 was not looked at
- [x] T050 [P] Update the spec 001 tasks file (`specs/auth/001-ops-auth0-tenants/tasks.md`) for the dev
  tasks completed in T017 and T022, and `specs/auth/004-svc-identity-dev-deploy/tasks.md` for this
  feature. Write `specs/auth/004-svc-identity-dev-deploy/README.md` summarising what was delivered,
  in the style of `specs/auth/002-svc-identity/README.md`
  - 2026-12-10: spec 001 T006–T012 stay open (they close after the Workspace-route swap); spec 001
    T014 has a note for the svc-identity dev half. This file is up to date. README.md written
- [x] T051 HELD Post the close-out comment on IPX-9499 mapping each Done-when item (1–10) to its
  evidence task. Move IPX-9499 through the governance turns that own its state. Comment on IPX-9500
  that dev svc-identity is live at `http://svc-identity:4024`, and on IPX-10629 (staging) with
  pointers to this spec's contracts
  - 2026-12-10: posted with the developer's approval. IPX-9499 comment `b9108299` (Done-when 1, 2,
    5–10 done; 3 and 4 open; interim conditions), IPX-9500 comment `e96b09d4` (address, issuer and
    audience, mesh principal, smoke sign-in handover), IPX-10629 comment `47d74eb2` (contracts, the
    role SQL, the role-check Job, lessons). IPX-9499 left In Progress because Done-when 3 and 4 are
    open
- [x] T052 HELD Push `004-svc-identity-dev-deploy` in ipx-specs (over HTTPS, using the alex-ipxos
  gh token) and open the spec PR
  - 2026-12-10: pushed (`4e1f062`) and opened as alex-ipxos/ipx-specs#2

---

## Follow-ups (recorded 2026-12-10, developer decision)

The spec closes with these open. Each one names the task that it closes.

1. **Database role swap (T020, T023; LLD Appendix B11).** A Postgres superuser runs
   `handoff/svc-identity-app-role.sql`, then the developer switches `DATABASE_URL` in Infisical
   `/svc-identity` to `svc_identity_app`. The pod picks it up on restart. Then re-arm
   `job-inspect-identity-role` with a new runId in `values-dev-ops-run.yaml`. Expect
   `result=pass fails=0`, then disarm.
2. **Smoke sign-in (T044, rest of T043).** Waits for IPX-9500 in dev. The first Ops Portal sign-in
   must give `201` and the second `200` with the same `userId`. Read `responseTime` from the
   svc-identity logs in Argo, and check Sentry under `ipx-dev`.
3. **AUDIT checks (T045–T047).** Someone with dev-cluster log access confirms the mesh mode and the
   live policy, that `sa/web-ipx-ops` is never denied, and that one call from `svc-ref` gives `401`
   plus one AUDIT denial. Comment on IPX-10628.
4. **Workspace sign-in route (T017).** Platform adds the Google redirect URI; then the swap in spec
   001's T006 notes.

---

## Dependencies and execution order

```text
Phase 1 (T001–T006)
  ├─► Phase 2 fix (T007–T016) ──────────┐
  └─► Phase 3 US1 prereqs (T017–T025) ──┤   (can run in parallel)
                                        ▼
                Phase 4 change 1 (T026–T034)   needs T016 tag, T024 DSN; merge needs T025
                                        ▼
                Phase 5 US3 migrate (T035–T039)   2a → verify → 2b
                                        ▼
                Phase 6 US2 enable + smoke (T040–T044)   🎯 MVP
                                        ▼
                Phase 7 US4 AUDIT checks (T045–T047)
                                        ▼
                Phase 8 close-out (T048–T052)
```

- Inside Phase 3, T019 → T020 → T021 → T022 (T022 also needs T017) → T023. T017 and T024 can run
  in parallel with the rest.
- Inside Phase 4, T026–T030 touch different files or sections and can be drafted together (T026 and
  T027 share a file: do them one after the other). T031 and T032 come after them.
- Story order is fixed by the deployment: US1 → US3 → US2 → US4. US5 runs through every change
  (render, diff, refusal checks, rollback).

## Parallel examples

- **Phase 2 and Phase 3 together**: one person runs the IPX-12004 `ipx-fix` cycle (T009–T014), while
  the Auth0 tenant (T017) and the Sentry project (T024) are delegated, and the Postgres work
  (T019–T020) goes to whoever has admin access.
- **Phase 2 RED**: T009 and T010 are separate test files, so they can be written in parallel.
- **Phase 4 drafting**: T029 (policy template) and T030 (LLD) can be written in parallel with
  T026–T028 (values files).

## Implementation strategy

1. **MVP = Phase 6 done.** svc-identity serves the smoke sign-in in dev. Everything before it is
   necessary, and nothing after it is needed to unblock IPX-9500.
2. Phases 7–8 complete the ticket's Done-when items 4 and 10 and the close-out.
3. Stop points: each HELD or LIVE task is a natural pause. The plan is safe to leave half-done at
   any checkpoint. Even after change 1 merges, nothing is running and nothing is armed.

## Done-when traceability (IPX-9499)

| Done-when | Tasks |
|---|---|
| 1 Runs from an existing tag; Synced/Healthy | T016, T031, T043 |
| 2 Migration exit 0 before enable; row present; disarmed | T037, T038, T039 |
| 3 Smoke 201 then 200 with the same userId | T044 |
| 4 AUDIT, single principal, denial behaviour | T045, T046, T047 |
| 5 Missing secret refuses start (local) | T032 |
| 6 Migration guard (local) | T032 |
| 7 Probes `/ready` and `/health` in the render | T042 (behaviour: IPX-10626 tests) |
| 8 Readiness never calls Auth0 | IPX-10626 unit test, cited in T042 |
| 9 Render scoped to svc-identity | T031, T035, T038, T042 |
| 10 Rollback documented | T041, T048 |
