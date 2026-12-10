# Contract: shared dev prerequisites (IPX-10627, IPX-9497 dev half)

These are live operator actions on shared platforms. Each one needs the developer's approval before
it runs (FR-016). Each can be delegated to someone with access to the platform. A delegate records
who did the step and when on the ticket, and the developer verifies the result (FR-021). Nothing
here goes into a repository except this description. Passwords and DSNs go only into Infisical or
the values file named.

## P1. Dev identity provider tenant (IPX-9497, spec 001)

Spec 001 tasks T006–T012 run for `ipx-platform-dev`. Then the dev part of T014 writes to Infisical
`/svc-identity` (dev):

- `IDENTITY_ISSUER` = `curl -s https://ipx-platform-dev.jp.auth0.com/.well-known/openid-configuration | jq -r .issuer`,
  byte-exact, ending in `/`;
- `IDENTITY_AUDIENCE` = `svc-identity`.

**Check**: spec 001's quickstart checklist passes for dev, and the stored issuer equals the published
issuer exactly.

**Tenant change (2026-12-04, developer decision)**: the dev tenant is `ipx-platform-dev` in the
identity provider's Japan region (`jp-1`, domain `ipx-platform-dev.jp.auth0.com`), not spec 001's
`ipxos-dev` in AU. This departs from spec 001 FR-002 (Australian region), and spec 001 needs an
amendment on IPX-9497. Every other spec 001 setting (connection, Action, API, application, URLs)
still applies to the new tenant.

**Interim sign-in route (2026-12-09, developer decision)**: the Google OAuth client has no redirect
URI for this tenant yet and only the platform team can add it, so dev runs on spec 001's sandbox
route (`google-oauth2` on Auth0 developer keys plus the email-suffix Action) until then. It changes
neither `IDENTITY_ISSUER` nor `IDENTITY_AUDIENCE`, so P1's values and this spec's steps stand. It
must be swapped to the Workspace route when platform is available (spec 001 tasks.md, T006 notes);
the swap includes deleting the `google-oauth2|…` platform users created meanwhile.

## P2. Postgres role and schema (IPX-10627 item 2)

Run as a Postgres admin on `devcore-ipxosai-postgresql`, in the shared app database that the factory
services use. Confirm which database first, from an existing `DATABASE_URL` such as
svc-crm-factory's.

```sql
CREATE SCHEMA identity;
CREATE ROLE svc_identity_app LOGIN PASSWORD '<generated, 32+ chars>';
REVOKE ALL ON SCHEMA public FROM svc_identity_app;
GRANT USAGE, CREATE ON SCHEMA identity TO svc_identity_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA identity GRANT ALL ON TABLES TO svc_identity_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA identity GRANT ALL ON SEQUENCES TO svc_identity_app;
```

Match the factory roles' grants if they differ, for example if `public` has been revoked from
`PUBLIC` database-wide. Record any difference on IPX-10627.

**Check** (connected as `svc_identity_app`):
- `SELECT 1;` succeeds.
- `CREATE TABLE identity.__probe(x int); DROP TABLE identity.__probe;` succeeds.
- `SELECT * FROM crm_factory.interaction LIMIT 1;` fails with permission denied. Repeat for every
  sibling schema present (`\dn`).
- `CREATE TABLE public.__probe(x int);` fails.

**Interim database credential (2026-12-10, developer decision)**: the T020 inspect Job (run
`20261210-9499b`) found that `/svc-identity`'s `DATABASE_URL` connects as the shared
`carrier_insure_owner`, which has USAGE and CREATE on every schema, and that the migration ran as it,
so it owns the `identity` objects. Nobody on this task can reach the database (no kubectl, and Argo
has no terminal), so dev runs on `carrier_insure_owner` until a Postgres superuser runs
[`handoff/svc-identity-app-role.sql`](../handoff/svc-identity-app-role.sql). That script moves every
`identity` object to `svc_identity_app` and sets its password. Then `DATABASE_URL` in Infisical is
switched to `svc_identity_app`, svc-identity is restarted, and `job-inspect-identity-role` is re-run
with a new runId; it must report `result=pass fails=0`. The script header has the exact order. Until
then P2 and P3 are not met, and T020 and T023 stay open.

## P3. Infisical `/svc-identity` (dev) (IPX-10627 item 1)

Create the folder `/svc-identity` in the shared project, environment `dev`, with:

- `DATABASE_URL` = `postgresql://svc_identity_app:<password>@devcore-ipxosai-postgresql.devcore-ipxosai.svc.cluster.local:5432/<db>?sslmode=disable&schema=identity`.
  Use the same `sslmode` as the sibling URLs, and exactly one `schema=identity`.
- `IDENTITY_ISSUER` and `IDENTITY_AUDIENCE` from P1.

The folder holds no other keys and no client credentials. The universal-auth identity that the
dev-ipxosai `InfisicalSecret`s use must be able to read the new folder. Check that it has the same
scope as `/svc-crm-factory`.

**Check**: the folder lists exactly the three keys, and the `DATABASE_URL` query string has exactly
one `schema`, equal to `identity`.

## P4. Sentry project (IPX-10627 item 3)

Create the project `svc-identity` (platform Node) in the shared organization, with the same team and
alert defaults as the sibling dev services. Record the DSN on IPX-9499. It goes into change 1 as
`SENTRY_DSN`.

**Check**: the project exists and the DSN parses (https, has a key and a numeric project ID).

## Gate

P1 to P4 all pass and are recorded before ipx-cd change 1 merges (FR-017–FR-019, SC-008).
