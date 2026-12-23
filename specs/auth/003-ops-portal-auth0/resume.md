# Resume here: IPX-9500 status at pause (2026-11-25, after the sandbox rehearsal)

Read this first in a new session, then [tasks.md](./tasks.md) and [runbook.md](./runbook.md).
When the work below is done, update this file or delete it. It is a pointer, not a status ledger.

## Update 2026-12-11 (newest)

- **Live steps done by the developer** in the `ipx-platform-dev` dashboard: T045 (`ipx-ops-auth0`
  app, host `ops-auth0.ipxos.dev`), T058 (`svc-identity` user access), T059 step 6 (`google-oauth2`
  enabled, interim route) and T060 (Infisical `/web-ipx-ops-auth0`). T059 stays open until the
  step 7 checks pass in T065.
- **Next: T065 [HUMAN]**, a local run against `ipx-platform-dev`. Point both the portal
  (`AUTH_AUTH0_ISSUER`) and svc-identity (`IDENTITY_ISSUER`) at
  `https://ipx-platform-dev.jp.auth0.com/`, use the real client id and secret (the developer puts
  them in `.env.local`; never through the agent), and a fresh `AUTH_SECRET` or cleared cookies
  (finding 5). Then T063 on the T065 SHA (rebase both PRs first if a T064 refresh is due).
- **T064 refresh started 2026-12-11** (developer's choice: rebase before T065). ipx#4687 rebased
  onto `main` `69bc191` and force-pushed: head **`8930dbb`** (41 commits plus one `style` commit
  for `main`'s newer lint rules). Locally: lint, format, typecheck pass; unit 25442 passed, 0
  failed (TZ=UTC). Old head kept as local branch `backup/ipx-9500-pre-rebase-81595d0`. Next:
  CI green (with `auth0-portal` E2E), governance re-run and re-sign, then T065 on the signed head.
- **Head is now `13eb8e5`.** CI on `8930dbb` failed one test: `auth0-sign-in.spec.ts` AC-1 looked
  for the text "Insure", which `main`'s brand refresh (IPX-11734, #4742) replaced with the
  "IPX Ops" logo image. `13eb8e5` uses the same check as `main`'s smoke test. **CI all green on
  `13eb8e5`** (10/10; E2E run 48838377537: 355 passed, 0 failed, 20 flaky outside
  `auth0-portal`). Next: governance re-run and re-sign on `13eb8e5`, then T065 on it.
- **Governance round 9 signed at `13eb8e5` (2026-12-11)**, local bundle only, not committed.
  - Pre-audit rerun: 0 findings.
  - Audit (auditor-cbcb3c63): pass-with-follow-ups. R9-A1 (platform-docs claim missed main's new
    IPX-11671 mirror doc) and R9-A2 (bundle shas pre-rebase; now repointed, map at
    `remediation_fix.rebase.sha_map`) were fixed and re-checked. R9-A3/A4 info.
  - verify-qa pass-with-skips (CI E2E 48838377537).
  - verify-gov signed by a separate verifier (verifier-6026f4a1), `sha256:00fccf7d…3b14`.
  - Stale but non-blocking in the bundle: `codacy`, `ci_gate` and `dependabot` carry older heads.
  - **Next: T065 [HUMAN] on `13eb8e5`.**

## Update 2026-12-10 (read before the rest; the sections below are from 2026-11-26)

- **Tenant**: `ipx-platform-dev` (jp-1), issuer `https://ipx-platform-dev.jp.auth0.com/`, replaces
  every `ipxos-dev` / `ipxos-dev.au.auth0.com` below. It has the `svc-identity` API and the IPX-9497
  `ipx-ops` app. No Workspace connection yet: interim `google-oauth2` route with the sandbox Action
  (spec 001 T006 notes). **Developer decision 2026-12-10: `ipx-ops-auth0` uses the same interim
  route** (auth0-application-setup.md, "Current dev tenant and interim route"; T059 note).
- **IPX-9499 is no longer a blocker**: svc-identity is live in dev at `http://svc-identity:4024`
  (spec 004, merged into ipx-specs `main`). Its mesh policy needs the `web-ipx-ops-auth0` principal
  before enforce (T044 note).
- **Approved to go ahead** with the live Auth0 steps: T045, T058, T059 (interim), then T060.
  No Auth0 CLI on the workstation; the developer does them in the dashboard.
- **Paused 2026-12-10 by the developer, before any live step.** Nothing has been created in
  Auth0 or Infisical yet. Resume with T045, T058 and T059 (interim) in the `ipx-platform-dev`
  dashboard, following auth0-application-setup.md steps 1–6 with host `ops-auth0.ipxos.dev`;
  then T060 (the agent gives the key list; the client id and secret are never pasted to the agent).
- **Likely needed before T063**: rebase ipx-cd#2405 and the code PR ipx#4687 (T064 refresh), then
  T065 on the new SHA.


| Piece | State |
|---|---|
| Code, `ipxos-ai/ipx` PR #4687 (`feat/ipx-9500-ops-portal-auth0`) | Ready for review, **do-not-merge** (FR-028). Head is now **`81595d0`**: the Try-again fix `34c9504` from the sandbox rehearsal (below) plus a one-line doc fix `81595d0` (audit finding R8-A1). **CI all green on `81595d0`.** Governance **re-signed at `81595d0` on 2026-11-26** (remediation round 8; local bundle only, not committed, as before). **0 unresolved review threads**: Sentry (double `normalizeAuthRequestUrl`, harmless on Node 22) and CodeQL (test-only stub redirect) were both answered and resolved on 2026-11-25. CodeQL alert #61 itself is **not** dismissed yet |
| Delivery, `ipxos-ai/ipx-cd` draft PR #2405 (`chore/ipx-9500-web-ipx-ops-auth0`) | T044 + T068 written. `web-ipx-ops-auth0` on `ops-auth0.ipxos.dev`, `enabled: false`, tag `PENDING-T063`. 0 lines of `web-ipx-ops` changed. **Do not merge before T067** |
| Specs (this branch) | T062, T068 ticked. Decisions recorded: host `ops-auth0.ipxos.dev`; `/web-ipx-ops-auth0` holds **copies** of the shared `/web-ipx-ops` keys (not a second mount) |
| T066 [HUMAN] | **PASS at `88627a8` on 2026-11-25. Sign-off posted on IPX-9500** (comment `b224c6fb`). Unit 24371 passed, typecheck pass. **The developer ticks the box** (an agent never ticks a [HUMAN] task) |
| Code tasks T002–T043, T069, T070 | Built on the code branch but still unticked in tasks.md. Tick them after a per-task check |

## Next steps, in order

0. **Housekeeping first** (developer):
   - **reboot the Mac** (still pending as of 2026-11-26, developer will do it later; 54 days up; TIME_WAIT sockets were stuck, and the stopgap `portrange.first=16384` is lost on reboot anyway)
   - after the reboot, start the proxy again if a local run is needed
   - delete the sandbox app `ipx-ops-auth0` in `dev-ipxos-play` once no further sandbox runs are wanted
   - delete the scratchpad `sandbox-auth0-creds.txt`
1. ~~Check CI on `34c9504`; re-run the governance chain~~ **Done 2026-11-26.** Round 8 in the bundle: finding R8-1 (Try-again loop), fix `34c9504` recorded honestly as orchestrator-inline work (no fixer agent, developer's choice). Pre-audit rerun 0 findings. Independent audit (auditor-1adbd0be) pass-with-follow-ups: R8-A1 low (sequence doc said Try again → `/sign-in`) fixed in `81595d0` and re-checked pass; R8-A2/A3 info, no action. verify-qa pass-with-skips (CI E2E run 45745500141, 373 passed, 2 unrelated flaky; plus the developer's sandbox check of AC-4). verify-gov signed by a separate verifier agent, `sha256:1f3ff3d6…8623`.

1a. **Tick T066 in tasks.md** (the developer does this; the sign-off is already posted).
2. ~~T066 re-run decision~~ **Decided 2026-11-26 by the developer: no T066 re-run** for the Try-again change; the PASS at `88627a8` stands.
3. **Get the developer's approval for the live steps**, then T045 (the Auth0 `ipx-ops-auth0` app in `ipxos-dev`, callbacks `https://ops-auth0.ipxos.dev/api/auth/callback/auth0` and `https://ipx-ops.localhost/api/auth/callback/auth0`), T058 (`svc-identity` audience), T059 (Workspace connection) and T060 (Infisical `/web-ipx-ops-auth0`: Auth0 id, secret and issuer, a new `AUTH_SECRET`, copies of the shared keys, no `AUTH_AUTHENTIK_*`). See [auth0-application-setup.md](./auth0-application-setup.md). It is not yet known whether the agent has Auth0 or Infisical access, or whether the developer does these by hand.
4. **T065 [HUMAN]**: a local run against the real tenant (blocked until IPX-9497 creates `ipxos-dev`; the sandbox rehearsal above passed), using the same setup as T066 (below), with the issuer switched to `https://ipxos-dev.au.auth0.com/` on both the portal and svc-identity.
5. Then T063 (build the T065 SHA), fill in T044's tag and `enabled: true`, **T067 [HUMAN]** approval, merge (that is the deployment), T047, T048.

**External blocker:** IPX-9499 (svc-identity to dev, owned by a teammate, In Progress) must land before T067. Its dev AuthorizationPolicy also needs the `web-ipx-ops-auth0` principal (noted in ipx-cd#2405).

## Sandbox rehearsal of T065 (2026-11-25, does **not** count as T065)

`ipxos-dev` does not exist yet (IPX-9497 T006 open, needs a Team Owner; `ipxos-dev.au.auth0.com` answers "Unknown host"). The developer chose to rehearse T065 against the EU sandbox `dev-ipxos-play` instead. It is the wrong region and signs in through the `google-oauth2` social connection, not Workspace, so it is a rehearsal, not the sign-off.

- Sandbox app `ipx-ops-auth0` created by the developer: localhost callback/logout/origin only, Authorization Code only, RS256, OIDC Conformant, `google-oauth2` the only connection; `svc-identity` **User-delegated Access** authorised (Client Access off). Probe: registered callback → `/u/login`; unregistered → 403.
- Local: ipx-t066 portal on the Auth0 arm (`AUTH_AUTH0_ISSUER=https://dev-ipxos-play.eu.auth0.com/`, entry gate on, bypass off), svc-identity-t066 with the same `IDENTITY_ISSUER`.
- Results: real ipxos.ai sign-in admitted (`identity.resolve` created, 578 ms); repeat sign-in `existing` (244 ms), DB shows one `google-oauth2` link → one platform user; personal Google account refused `domain_refused` at info; svc-identity accepted the real token on both resolves (issuer, `aud` ∋ `svc-identity`, RS256).
- **Bug found and fixed**: after a refusal, Try again restarted sign-in with no prompt, so Auth0/Google silently reused the refused account and the operator bounced back to the refusal page (an apparent loop). Fix `34c9504` (RED `8da5b9b`): on auth0, Try again → `/api/auth/signin/auth0?callbackUrl=%2Fmonitor&prompt=login`; the re-posted sign-in forwards **only** an allow-listed `prompt=login` (Auth.js copies every query param into the authorize URL, so `connection`, `audience`, `redirect_uri`, `callbackUrl` from a link no longer reach Auth0). Authentik arm unchanged. Verified on the sandbox: Try again shows the Auth0 login page, then Google's account picker. **No tenant change needed** (no Google `prompt` upstream param).
- Sandbox creds: in the scratchpad `sandbox-auth0-creds.txt` and the ipx-t066 `.env.local` (gitignored). The portal `.env.local` before the rehearsal is in the scratchpad as `env.local.before-sandbox`. Delete the sandbox app when done with it.

## Open findings from T066 (none blocking)

1. **E4 log values:** a stopped svc-identity and a timeout both log `identity.resolve=unavailable`; data-model E4 expects `unreachable` and `timeout` (`apps/ipx-ops/src/server/auth/platform-user.server.ts:96-98`). Fix at the next T064 refresh, not on the signed SHA.
2. **Health check:** a misconfigured portal still answers `/api/health` 200 while every gated route answers 500 (config is parsed on the first gated request, research R4). Decide whether that is acceptable or file a follow-up.
3. **Triple records:** in two refusal rows (access_denied, user_disabled), three sign-in attempts were logged about 1.2 s apart, possibly from a single click. Watch for it in T065.
4. **Tidy-up at the next refresh:** handle the double request copy in `apps/ipx-ops/src/routes/api/auth/$.ts`.
5. **(rehearsal)** A session cookie from the stub run stayed valid after the issuer was switched to the sandbox, because `AUTH_SECRET` was unchanged (the session is not bound to the issuer). Cannot happen deployed (new `AUTH_SECRET`); for local runs, change `AUTH_SECRET` or clear cookies when switching issuer.
6. **(rehearsal)** The `svc-identity` API's access policy on a tenant can be **per-app authorisation**: setup-guide step 4 is then required (authorise User-delegated Access, not Client Access). Expect the same on `ipxos-dev`.
7. **T049 quickstart and `.env.example` fixes:**
   - `sudo pnpm exec portless proxy start --https` must run first
   - local svc-identity listens on `4024`, not `localhost:3000`
   - the AC-9 row needs `AUTH_ENTRY_GATE_ENABLED=0`
   - svc-identity needs `IDENTITY_ISSUER=http://127.0.0.1:3026/` for the stub
   - restarting the stub needs a svc-identity restart (new signing key)
   - the replay row cannot be run from browser history, because sign-out immediately starts a new sign-in; use a direct request
   - a Mac up for more than ~49.7 days stops reaping TIME_WAIT sockets; a long local run (or the full unit suite) then exhausts ephemeral ports and everything fails with `EADDRNOTAVAIL`. Reboot, or `sudo sysctl -w net.inet.ip.portrange.first=16384` as a stopgap (applied 2026-11-25, lasts until reboot)
   - the repo's hooks need Node 24 (`~/.nvm/versions/node/v24.22.1`); on Node 22 the oxlint plugin fails to load

## Deferred by the developer

- **Login page branding (IPX Insure logo and name):** not now. When it is wanted, it is tenant-wide Auth0 config, not code:
  - Settings > General > Friendly Name `IPX Insure`
  - Branding > Universal Login: logo at a public HTTPS URL (PNG about 150×150; artwork in `packages/logos/assets/ipx-combined.svg`, not yet hosted anywhere public)
  - optionally, the login prompt text
  - do **not** add it to the IPX-9497 runbook until the developer asks

## Local state at pause

- Stopped: portal, svc-identity. Still running: the portless proxy (root) and the `svc-identity-t066` Postgres container (`npm run db:down` to stop).
- ipx-t066 is detached at **`34c9504`**, and its `.env.local` is on the **sandbox Auth0 arm**:
  - `AUTH_PROVIDER=auth0`
  - issuer `https://dev-ipxos-play.eu.auth0.com/`, with the sandbox client id and secret
  - entry gate on, bypass off
- svc-identity-t066 `.env` has `IDENTITY_ISSUER=https://dev-ipxos-play.eu.auth0.com/`. Point both back at `http://127.0.0.1:3026/` for stub runs.
- The local svc-identity DB was emptied on 2026-11-25 for a demo (0 links, 0 users; schema and migrations kept). The next sign-in creates a fresh platform user.
- Use Node 24 (`~/.nvm/versions/node/v24.22.1/bin`) for git hooks in the ipx repo.

## The T066/T065 local setup (to rebuild it)

- Worktrees: `ipx-specs/repos/ipx-t066` (ipx at `88627a8`) and `ipx-specs/repos/svc-identity-t066` (svc-identity `origin/main`, `a2bc94f`). `~/ipxos/svc-identity` itself is stale at "Initial commit".
- Proxy: `sudo pnpm exec portless proxy start --https` from `ipx-t066/apps/ipx-ops`, run by the developer in their own terminal.
- Stub: `node e2e/support/upstreams/oidc-stub.mjs 3026`. Control it with `POST /__control {"mode":...}` and `{"reset":true}`.
- svc-identity: in `.env`, set `IDENTITY_ISSUER=http://127.0.0.1:3026/` and `ENVIRONMENT=local`, then `npm run db:up && npm run db:migrate && npm run dev` (port 4024, DB container `svc-identity-t066-postgres-1`).
- Portal `.env.local` (Auth0 arm):
  - `AUTH_PROVIDER=auth0`
  - `AUTH_AUTH0_ISSUER=http://127.0.0.1:3026/`
  - `AUTH_AUTH0_ID=ipx-ops-auth0-e2e`
  - `AUTH_AUTH0_SECRET=local-stub-secret`
  - `AUTH_AUTH0_AUDIENCE=svc-identity`
  - `SVC_IDENTITY_API_URL=http://127.0.0.1:4024`
  - `AUTH_BYPASS=0`
  - a generated `AUTH_SECRET`

  At pause it was left on the **Authentik arm**: no `AUTH_PROVIDER`, `AUTH_BYPASS=1`, `AUTH_ENTRY_GATE_ENABLED=0`.
- `test:e2e` cannot run locally without `ldcli`. Use CI's E2E run on the same SHA (run 44916151224 for `88627a8`).

## T066 sign-off as posted (IPX-9500 comment b224c6fb; the unit result there reads 1809 files, 24371 passed)

```
[HUMAN SIGN-OFF] T066 — Alexander Valyalkin, 2026-11-25, 88627a844eca05e970d8fd8087ca3126562ec086, PASS, local setup against the stub

Setup: clean worktrees, ipx at 88627a8 (verify-gov signed head), svc-identity origin/main (a2bc94f) with IDENTITY_ISSUER=http://127.0.0.1:3026/, ENVIRONMENT=local. In-repo OIDC stub on 3026, real svc-identity on 4024, portal at https://ipx-ops.localhost. The agent ran the setup commands and the stub/svc-identity switches at my request; I did every browser check and judged each result.

Auth0 arm (AUTH_PROVIDER=auth0, AUTH_BYPASS=0)
- Sign-in through the stub: no form, no account creation, landed on /monitor in under 30 s (SC-001). "Auth0 portal" marker present on a sample screen in each workspace.
- /api/auth/session: user.id is the provider subject, platformUserId a separate UUID; the same platformUserId after signing out and back in (log: identity.resolve created, then existing).
- Session cookie ipx-ops-auth0.session-token; no authjs.* cookie from this portal.
- Refusals, each ending outside the portal with no session cookie:
  - access_denied → "Access is limited to ipxos.ai accounts", domain_refused, info level (no Sentry) — AC-4
  - svc-identity stopped → "We could not complete sign-in. Please try again.", platform_user_missing, warn — AC-5
  - user DISABLED → "Your access is not available. Contact the platform team.", identity.resolve=user_disabled, info — AC-5
  - svc-identity frozen → retry message after 3.0 s (identity.duration_ms 3005), no hang — AC-5
  - stub stopped → "Sign-in is temporarily unavailable. Try again shortly.", provider_unavailable, warn — AC-6
  - replayed callback → 302 /sign-in?error=callback_rejected, logged callback_rejected. Verified by a direct request; the browser-history variant was inconclusive because sign-out immediately starts a new sign-in — AC-6
- Config: AUTH_AUTH0_ISSUER removed → refuses to serve, the error names the key only; AUTH_PROVIDER=auth-zero → refuses ("must be one of: authentik, auth0"), no Authentik fallback — AC-7
- AUTH_BYPASS=1, ENVIRONMENT=development, entry gate off → dev picker works, zero stub authorize calls, zero svc-identity calls — AC-9
- Log scan: no token, authorisation code, client secret, email or name in any portal log line — AC-12

Current portal (AUTH_PROVIDER unset): sign-in path /api/auth/signin/authentik, dev bypass and officer switch as today, no Auth0 marker, no ipx-ops-auth0.* cookie — AC-8

Suites (no new env key, TZ=UTC): typecheck pass; unit <RESULT>; test:e2e not run locally (ldcli not installed), CI E2E green on this SHA (run 44916151224, including the auth0-portal project).

Findings, none blocking: (1) identity.resolve logs "unavailable" for both down and timeout; E4 expects unreachable/timeout (platform-user.server.ts:96-98). (2) A misconfigured portal still answers /api/health 200 while gated routes 500. (3) Two refusal rows logged three attempts about 1.2 s apart; watch in T065. (4) Quickstart and .env.example fixes for T049: sudo portless proxy start, svc-identity port 4024 (not 3000), AC-9 needs AUTH_ENTRY_GATE_ENABLED=0, svc-identity issuer pointed at the stub, a stub restart needs a svc-identity restart.
```

## Update 2026-12-12

- T065 PASS on `13eb8e5`, run by the developer; sign-off on IPX-9500. T059 done in the same run.
- T063: `web-ipx-ops:0.21.0-13eb8e5` built (ipx run `48995994108`), no `latest`, no ipx-cd image bump.
- T044: ipx-cd#2405 rebased and updated to `8f4ff53d` (draft, CI green): enabled, tag `0.21.0-13eb8e5`, CPU 100m, `sa/web-ipx-ops-auth0` in `svc-identity-ingress`. Render against `main` changes no `web-ipx-ops` object.
- Infisical `/web-ipx-ops-auth0` re-synced, confirmed by the developer.
- **Next: T067 [HUMAN]**, then mark #2405 ready and merge (the merge is the deployment). Before merging, note `web-ipx-ops`'s tag and pod start times. After: runbook §3/§4, T047, T048, T051.
- 16:46Z: the developer merged #2405 (`0310e17d`) before posting T067. Argo's dry-run then failed on the release's VirtualService (no Istio CRD in dev), blocking the whole `dev-ipxosai` sync. Fixed by ipx-cd#2797 (`virtualService.enabled: false`), merged 16:59Z (`f7e75327`). Runbook §2 now has the check.
- `ops-auth0.ipxos.dev` has no DNS record: it needs a public hostname on the gke-dev Cloudflare tunnel (doc for the tunnel owner: https://claude.ai/artifact/F8yXim2M8yF5gZfymyUALg). The svc-identity mesh policy change in #2405 is inert in dev (the app disables AuthorizationPolicies).
- Still to do: T067 sign-off (record it as after the merge), the tunnel hostname, then §3/§4, T047, T048, T051.
- 17:05Z: Argo synced `f7e75327`. `web-ipx-ops-auth0` Deployment Healthy, 1 pod (rev 1, ReplicaSet `web-ipx-ops-auth0-699d7675d`): it started clean, so its configuration validated (FR-018). `web-ipx-ops` untouched: its ReplicaSet dates from about 16:41Z, the `main` auto-bump to `0.21.0-699359b` (16:40:53Z), before #2405 merged.

### Resume here (paused 2026-12-12 17:05Z)

1. **Cloudflare tunnel hostname** for `ops-auth0.ipxos.dev`: waiting on whoever manages the gke-dev tunnel (doc: https://claude.ai/artifact/F8yXim2M8yF5gZfymyUALg). Check with `dig +short ops-auth0.ipxos.dev`; it had no record at 17:05Z.
2. **T067 [HUMAN]**: the developer posts the sign-off on IPX-9500, noting it was recorded after the merge, with `web-ipx-ops` at `0.21.0-699359b` and its pod start time (about 16:41Z).
3. Then runbook §3 (the outside checks by the agent: health, signed-out redirect to Auth0, cookie flags, callback host, no secrets in the page), T047 [HUMAN], T048 [HUMAN], T051.
4. Bookkeeping: tick T044 once §3 passes; verify and tick code tasks T002–T043, T069, T070; T066 tick by the developer.
5. Local: svc-identity-t066 `.env` still points at `ipx-platform-dev` (originals in the session scratchpad, may be cleared); its DB containers are stopped, not removed.

## Update 2026-12-13

- **Tunnel hostname done** by the tunnel owner (IPX-9500 comment, 11:55Z): `ops-auth0.ipxos.dev` on
  tunnel `gke-dev` → `http://web-ipx-ops-auth0.dev-ipxosai.svc.cluster.local:3000`, Cloudflare Access
  policy the same as `ops.ipxos.dev`; they report health 200 and the Auth0 redirect to
  `ipx-platform-dev.jp.auth0.com`. Checked by the agent: DNS resolves (Cloudflare); every path,
  `/api/health` included, answers 302 to the Access login without an Access session (same as
  `ops.ipxos.dev`). So §3 runs in the developer's browser after the Access login; runbook §3 now says so.
- **T067 [HUMAN] still not posted** on IPX-9500 (checked 2026-12-13).

### Resume here (2026-12-13)

1. T067 sign-off by the developer (recorded after the merge; `web-ipx-ops` at `0.21.0-699359b`, pod from about 16:41Z 2026-12-12).
2. Runbook §3 in the browser (behind Access), then §4 / T047 [HUMAN], T048 [HUMAN], T051.
3. Bookkeeping as in the 2026-12-12 block (items 4–5).
4. Open question for the developer: runbook FR-014 still expects the next visit after sign-out to ask
   for Google sign-in again. In T065 it was silent (`/v2/logout` ends the Auth0 session, not
   Google's). Proposed: change that expected result before §3. Not changed yet.
5. Restart: read this block, `dig +short ops-auth0.ipxos.dev`, and search IPX-9500 comments for
   `T067` (Linear key in `~/.config/linear/api-key`).

## Update 2026-12-23: rebased onto `main` and redeployed

- **Rebase**: ipx#4687 rebased onto `main` (546 commits behind) and force-pushed: head **`e62c2514d`**
  (43 commits plus two new ones). Conflicts in `config.ts` (main dropped casts, the branch adds a
  `provider` argument: kept both), `CONTEXT.md` and `lessons-learned.md` (main's tables with the
  branch's rows re-added). `879afc5f5` fixes main's new lint rules and oxfmt; `e62c2514d` renumbers
  the ADR **0052 → 0058**, because `main` took 0052 (`0052-intake-trace-cohort-grant`, IPX-11828).
  Old head kept as local branch `backup/ipx-9500-pre-rebase-13eb8e5`.
- **Checks**: locally lint, typecheck, oxfmt pass; unit 27327 passed, 0 failed (TZ=UTC). CI green
  on `e62c2514d` (E2E run 51369353031: 387 passed, 0 failed, 1 flaky outside `auth0-portal`).
- **T065 waived by the developer for the rebase** (2026-12-23). T065's PASS is on `13eb8e5`; the
  deployed SHA has no T065 of its own. **The developer's "just deploy" stands as T067 for this
  redeploy.** Governance was **not** re-run: the round 9 signature (`13eb8e5`) is stale.
- **T063**: run 51376637135 built `web-ipx-ops:0.24.1-e62c251` (digest `sha256:ea47a5b8…f18367`);
  `Dispatch Dev Image Update` skipped.
- **T044 tag bump**: ipx-cd#3266 (one line, `web-ipx-ops-auth0` tag only) merged 16:31:21Z
  (`6673722e`). Before the merge `web-ipx-ops` was at `0.24.1-577c136`.
- **Not yet confirmed**: the Argo sync and the new pod (no dev-cluster access; the host is behind
  Cloudflare Access). The developer checks in Argo / the browser.
- **Known gap**: the auth0 release has no `VAULT_BASE_URL` (on `web-ipx-ops` since ipx-cd#3198), and
  `/web-ipx-ops-auth0` may lack shared keys added since 2026-12-12 (for example `VAULT_JWT_SECRET`).
  They are read on use, not at start-up: the claim document Vault read is unavailable on this portal
  until they are added.
- Spec ADR references now say ADR-0058. ipx-cd#2325 (LLD amendment, open) still cites ADR-0052.
