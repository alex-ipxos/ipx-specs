# Quickstart: verify svc-identity in dev

How to prove each stage works. Contracts: [ipx-cd-values.md](contracts/ipx-cd-values.md),
[prerequisites.md](contracts/prerequisites.md). Run the cluster commands with read access to
`dev-ipxosai`. Every merge and every live step needs the developer's approval first (FR-016).

Paths are relative to `ipx-specs/repos/ipx-cd` unless stated. Set:

```sh
C=dev-ipxosai-services
WL="-f $C/values.yaml -f $C/values-dev.yaml -f $C/values-workloads.yaml"
OPS="-f $C/values.yaml -f $C/values-dev.yaml -f $C/values-dev-ops-jobs.yaml -f $C/values-dev-ops-run.yaml"
```

## 0. Prerequisites pass (US1, SC-008)

Every check in [prerequisites.md](contracts/prerequisites.md) P1–P4 is recorded on its ticket.

## 1. The svc-identity fix works with a schema (research R1, R2), local

In `ipx-specs/repos/svc-identity-<branch>`:

```sh
npm ci && cp .env.example .env && npm run db:up
DATABASE_URL='postgresql://identity_user:identity_password@localhost:5446/svc_identity_dev?schema=identity' npm run db:migrate
DATABASE_URL='postgresql://identity_user:identity_password@localhost:5446/svc_identity_dev?schema=identity' npm run dev
```

Then mint a local-idp token (quickstart of spec 002) and call `POST /v1/users/me` twice. **Expect**
`201` and then `200` with the same `userId`. `psql … -c '\dt identity.*'` shows both tables, and
`\dt public.*` shows neither. `npm test` and `npm run test:integration` pass.

## 2. Refusal paths, local (FR-005, FR-007, SC-007)

```sh
IMG=ghcr.io/ipxos-ai/svc-identity:<tag>
docker run --rm -e NODE_ENV=production -e ENVIRONMENT=development \
  -e IDENTITY_ISSUER=https://example.invalid/ $IMG          # no DATABASE_URL
docker run --rm -e NODE_ENV=production -e ENVIRONMENT=development \
  -e DATABASE_URL=postgresql://x@host.docker.internal:5446/x?schema=identity $IMG   # no IDENTITY_ISSUER
```

**Expect**: a non-zero exit. The log names `DATABASE_URL`, then `IDENTITY_ISSUER`, and never prints
a value.

Copy the `args` script of `job-migrate-identity` from the rendered ops chain into a file and run it
in the image against the Compose Postgres three times: with `?schema=public`, with no `schema`, and
with `?schema=identity&schema=identity`. **Expect** exit 1 before any `prisma` command, and no
`_prisma_migrations` table in any schema.

## 3. Render and diff each change (FR-011, SC-005)

```sh
git worktree add /tmp/cd-main origin/main   # baseline, once
for chain in WL OPS; do
  eval "helm template dev-ipxosai $C \${$chain}" > /tmp/new-$chain.yaml
  (cd /tmp/cd-main && eval "helm template dev-ipxosai $C \${$chain}") > /tmp/old-$chain.yaml
  diff /tmp/old-$chain.yaml /tmp/new-$chain.yaml
done
```

**Expect** per change, exactly the resources listed in [ipx-cd-values.md](contracts/ipx-cd-values.md),
all named `svc-identity*`, `infisical-svc-identity` or `job-migrate-identity*`. Also confirm the tag
exists:

```sh
gh api orgs/ipxos-ai/packages/container/svc-identity/versions --jq '.[].metadata.container.tags[]' | grep -x '<tag>'
```

## 4. After change 1 merges

- Argo `dev-ipxosai` is Synced/Healthy.
- `kubectl -n dev-ipxosai get secret svc-identity-secrets -o jsonpath='{.data}' | jq 'keys'` lists
  exactly `DATABASE_URL`, `IDENTITY_AUDIENCE` and `IDENTITY_ISSUER`.
- No other app in Argo changed health (SC-006).

## 5. Migration (change 2a, then 2b) (US3, SC-003)

After 2a syncs `dev-ipxosai-ops`:

```sh
kubectl -n dev-ipxosai logs job/job-migrate-identity-<runId> -c job-migrate-identity
```

**Expect** `DATABASE_PREFLIGHT connectivity=ok schema=identity`, then the applied migration, then
exit 0, and the Job `Succeeded`. Then, as `svc_identity_app`:

```sql
SELECT migration_name, finished_at, rolled_back_at FROM identity._prisma_migrations;
```

**Expect** exactly one row, `20261105090000_init_platform_user_identity_link`, with `finished_at`
set. Merge 2b (disarm). Argo prunes the Job, and no `job-migrate-identity-*` remains.

On `Failed` or `DeadlineExceeded`: stop. Follow runbook R1 in
`svc-identity/docs/observability/ipx-9499-observability.md` and re-arm only with a new runId.

## 6. Switch on (change 3) (US2, SC-001, SC-002)

- `kubectl -n dev-ipxosai get pods -l app=svc-identity` shows `1/1 Running`, Ready.
- Argo `dev-ipxosai` is Synced/Healthy.
- From the `web-ipx-ops` pod:
  ```sh
  kubectl -n dev-ipxosai exec deploy/web-ipx-ops -- \
    node -e "fetch('http://svc-identity:4024/ready').then(r=>console.log(r.status))"
  ```
  **Expect** `200`.
- Smoke sign-in. Get an ipx-platform-dev access token for audience `svc-identity` (spec 001 quickstart
  step 6, done locally; never paste the token anywhere). Then from the `web-ipx-ops` pod, POST
  `http://svc-identity:4024/v1/users/me` with `Authorization: Bearer $TOKEN` twice, timing each call.
  **Expect** `201 {created:true}` in under 3.5 s, then `200` with the same `userId` and
  `created:false` in under 0.5 s.

## 7. Mesh policy in AUDIT (US4, SC-004)

```sh
kubectl get ns dev-ipxosai --show-labels       # ambient vs sidecar (research R7)
kubectl -n dev-ipxosai get authorizationpolicy svc-identity-ingress -o yaml   # action: AUDIT, one principal
```

Ambient: `kubectl -n istio-system logs ds/ztunnel --since=10m | grep 'svc-identity'`.

- After the smoke call from `web-ipx-ops`: **no** denial naming `sa/web-ipx-ops`.
- From one other pod, for example `deploy/svc-ref`, call `POST http://svc-identity:4024/v1/users/me`
  without a token. **Expect** `401 invalid_token` from the service, and exactly one AUDIT denial
  naming that pod's principal.

## 8. Readiness behaviour (FR-009, edge cases)

Not tested by breaking dev. Cite IPX-10626's integration tests (`tests/integration/ready.test.ts`).
Confirm in the rendered Deployment that readiness is `/ready` and liveness is `/health`.

## 9. Close-out

The LLD is in the deployed state with §17 rollback. Linear comments are posted on IPX-9499 and
IPX-10627, and on the fix sub-issue. Nothing is left `enabled: true` in `values-dev-ops-run.yaml`
for svc-identity.
