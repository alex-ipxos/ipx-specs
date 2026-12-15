# svc-identity in the dev environment

**Status**: running in dev since 2026-12-10, with follow-ups open (see below) ·
**Linear**: [IPX-9499](https://linear.app/ipxos-ai/issue/IPX-9499), blockers
[IPX-10627](https://linear.app/ipxos-ai/issue/IPX-10627) and the dev half of
[IPX-9497](https://linear.app/ipxos-ai/issue/IPX-9497), fix [IPX-12004](https://linear.app/ipxos-ai/issue/IPX-12004) ·
**Design**: svc-identity ADR-0002 (Graeme Kelly, taken over 2026-12-02) · **LLD**:
`ipx-cd/docs/services/svc-identity.md`

## What it delivers

svc-identity ([spec 002](../002-svc-identity/README.md)) runs in `dev-ipxosai` as one replica on
port 4024 (image `2527751`), so the dev Ops Portal can turn an Auth0 sign-in into a platform user ID
(IPX-9500). It has no public route: the only expected caller is `web-ipx-ops`, inside the mesh.

- **Config:** `DATABASE_URL`, `IDENTITY_ISSUER` (`https://ipx-platform-dev.jp.auth0.com/`) and
  `IDENTITY_AUDIENCE` (`svc-identity`) come from Infisical `/svc-identity` (dev) through
  `svc-identity-secrets`. The service refuses to start if any of them is missing or invalid; dev
  proved this when the issuer and audience were stored under swapped keys.
- **Data:** schema `identity` in the shared dev Postgres (`carrier_insure`), created by the one-shot
  `job-migrate-identity` before the service was switched on (migration
  `20261105090000_init_platform_user_identity_link`, run `20261210-9499`).
- **Health:** readiness `/ready` checks Postgres only, never Auth0. Liveness `/health` is static.
- **Mesh:** AuthorizationPolicy `svc-identity-ingress` names `web-ipx-ops` as the only expected
  caller, at `action: AUDIT`. Other callers are logged, not blocked (TRU.IAM.R68, network half).
- **Errors:** Sentry project `svc-identity`, environment `ipx-dev`.

## How it was rolled out

Each step was a separate ipx-cd PR, merged only after the developer approved it:

| Step | PR | Merge |
|---|---|---|
| Runtime schema fix in the service (IPX-12004) | svc-identity#5 | image `2527751` |
| Change 1: stanza (disabled), Infisical sync, migrate Job (disabled), AUDIT policy | ipx-cd#2723 | `aa4bbade` |
| Change 2a: arm the migration | ipx-cd#2752 | `27cb1cdd` |
| Change 2b: disarm it | ipx-cd#2754 | `43b7256b` |
| Database role check: add and arm `job-inspect-identity-role` | ipx-cd#2756 | `4c576344` |
| Disarm the role check | ipx-cd#2758 | `ec22682d` |
| Change 3: switch on, LLD to deployed state | ipx-cd#2759 | `2be04ca0` |

**Rollback:** set `services.svc-identity.enabled: false`, or revert `2be04ca0`. Either removes only the
Deployment, Service and ServiceAccount. The schema, its rows and the Secret stay (LLD §17).

## Follow-ups (not done)

1. **Database role swap.** svc-identity connects as the shared `carrier_insure_owner`, which can
   reach every service's schema. A Postgres superuser runs
   [`handoff/svc-identity-app-role.sql`](handoff/svc-identity-app-role.sql). It moves `identity` to
   `svc_identity_app` and sets that role's password. Then `DATABASE_URL` is switched in Infisical, the
   pod restarted, and `job-inspect-identity-role` re-run with a new runId to `result=pass`. Closes
   T020 and T023, and LLD Appendix B11.
2. **Smoke sign-in (T044).** This waits for IPX-9500 in dev. The first Ops Portal sign-in must give
   `201`, the second `200` with the same `userId`. Timings come from the svc-identity request logs.
3. **AUDIT checks (T045–T047).** These need dev-cluster log access: confirm `web-ipx-ops` is never
   denied, and that a call from another workload is logged once.
4. **Workspace sign-in route (T017).** Dev runs on the interim sandbox Google route until platform
   adds the redirect URI (spec 001 T006 notes).
5. **Remaining T043 checks.** `/ready` from `web-ipx-ops` (covered by item 2) and events in Sentry
   under `ipx-dev`.

Nobody on this task had dev-cluster kubectl access, an Argo pod terminal, or permission to delete or
restart pods. The follow-ups need someone who has, or the IPX-9500 rollout.

## Documents in this folder

| File | Contents |
|---|---|
| [spec.md](spec.md) | User stories, requirements, success criteria |
| [plan.md](plan.md) | Technical plan, workspace and delivery constraints |
| [research.md](research.md) | Decisions R1–R12 and the alternatives rejected |
| [data-model.md](data-model.md) | Entities touched by the rollout |
| [contracts/](contracts/) | ipx-cd values contract and platform prerequisites P1–P4 |
| [quickstart.md](quickstart.md) | How each stage is verified |
| [handoff/](handoff/) | The `svc_identity_app` swap script for a database superuser |
| [tasks.md](tasks.md) | Task list T001–T052, with dated evidence on each task |
