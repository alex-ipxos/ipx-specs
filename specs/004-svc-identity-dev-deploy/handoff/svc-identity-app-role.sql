-- svc-identity: move the dev `identity` schema onto its own role, `svc_identity_app` (IPX-9499,
-- IPX-10627, spec 004 prerequisite P2).
--
-- Why: svc-identity's Infisical DATABASE_URL uses the shared `carrier_insure_owner`, which has
-- CREATE and USAGE on every service schema. The 20261105090000 migration ran as that role, so it owns
-- the objects in `identity`. This script gives those objects to `svc_identity_app` so the service
-- and its future migrations can run as that role alone.
--
-- Who: a Postgres SUPERUSER on devcore-ipxosai-postgresql (the `postgres` user; its password is
-- AUTHENTIK_POSTGRESQL_PASSWORD in the devcore-ipxosai `app-secrets`). The script refuses anyone else.
--
-- How (interactive, so the final \password can prompt):
--   kubectl -n devcore-ipxosai cp svc-identity-app-role.sql devcore-ipxosai-postgresql-0:/tmp/
--   kubectl -n devcore-ipxosai exec -it devcore-ipxosai-postgresql-0 -- \
--     psql -U postgres -d carrier_insure -f /tmp/svc-identity-app-role.sql
--   kubectl -n devcore-ipxosai exec devcore-ipxosai-postgresql-0 -- rm /tmp/svc-identity-app-role.sql
--
-- What it touches: only objects in schema `identity` and the role `svc_identity_app`. It never uses
-- REASSIGN OWNED (that would take every service's tables). It is safe to run twice.
--
-- Order of the whole swap (keep the gap short: svc-identity, if already running on the owner role,
-- loses access to its tables between steps 1 and 3):
--   1. Run this script. At the \password prompt, enter a new password generated with
--      `openssl rand -hex 24` (hex, so the URL needs no escaping).
--   2. Put that password into Infisical (vault.ipxos.dev, project 2ba169be-…, env dev, folder
--      /svc-identity): edit DATABASE_URL, replace `carrier_insure_owner:<old>` with
--      `svc_identity_app:<new>`. Keep host, port, database, sslmode and exactly one
--      `schema=identity`. Touch no other key. Do not paste the password anywhere else.
--   3. Wait about 60 s for the InfisicalSecret to resync svc-identity-secrets in dev-ipxosai. If
--      svc-identity is running, restart its Deployment in Argo (app dev-ipxosai, the Deployment's
--      menu, Restart); envFrom is read only at pod start.
--   4. Re-run job-inspect-identity-role in ipx-cd with a new runId. Expect `result=pass fails=0`.

\set ON_ERROR_STOP 1

SELECT rolsuper AS is_superuser FROM pg_roles WHERE rolname = current_user \gset
\if :is_superuser
\else
  \echo 'ABORT: run as a superuser (postgres).'
  \quit
\endif

SELECT current_database() = 'carrier_insure' AS right_db \gset
\if :right_db
\else
  \echo 'ABORT: connect to database carrier_insure.'
  \quit
\endif

SELECT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'identity') AS has_schema \gset
\if :has_schema
\else
  \echo 'ABORT: schema identity does not exist.'
  \quit
\endif

BEGIN;

SELECT NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'svc_identity_app') AS need_role \gset
\if :need_role
  CREATE ROLE svc_identity_app LOGIN;
\endif

ALTER ROLE svc_identity_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS NOREPLICATION;
REVOKE ALL ON SCHEMA public FROM svc_identity_app;
GRANT USAGE, CREATE ON SCHEMA identity TO svc_identity_app;

DO $$
DECLARE
  r record;
BEGIN
  -- Tables, partitioned tables, views, materialized views, foreign tables. Indexes and
  -- table-owned sequences follow their table.
  FOR r IN
    SELECT c.relname, c.relkind
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'identity' AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
  LOOP
    EXECUTE format(
      CASE r.relkind
        WHEN 'v' THEN 'ALTER VIEW identity.%I OWNER TO svc_identity_app'
        WHEN 'm' THEN 'ALTER MATERIALIZED VIEW identity.%I OWNER TO svc_identity_app'
        WHEN 'f' THEN 'ALTER FOREIGN TABLE identity.%I OWNER TO svc_identity_app'
        ELSE 'ALTER TABLE identity.%I OWNER TO svc_identity_app'
      END, r.relname);
  END LOOP;

  -- Standalone sequences (not owned by a table column).
  FOR r IN
    SELECT c.relname
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'identity' AND c.relkind = 'S'
      AND NOT EXISTS (
        SELECT 1 FROM pg_depend d
        WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid
          AND d.refclassid = 'pg_class'::regclass AND d.deptype IN ('a', 'i'))
  LOOP
    EXECUTE format('ALTER SEQUENCE identity.%I OWNER TO svc_identity_app', r.relname);
  END LOOP;

  -- Enums, domains, ranges and standalone composite types (array types follow).
  FOR r IN
    SELECT t.typname
    FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'identity'
      AND (t.typtype IN ('e', 'd', 'r')
           OR (t.typtype = 'c' AND (SELECT relkind FROM pg_class WHERE oid = t.typrelid) = 'c'))
  LOOP
    EXECUTE format('ALTER TYPE identity.%I OWNER TO svc_identity_app', r.typname);
  END LOOP;

  -- Functions and procedures.
  FOR r IN
    SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'identity'
  LOOP
    EXECUTE format('ALTER ROUTINE identity.%I(%s) OWNER TO svc_identity_app', r.proname, r.args);
  END LOOP;
END
$$;

COMMIT;

\echo '-- Objects in identity and their owners (every row must say svc_identity_app):'
SELECT c.relname AS object, c.relkind AS kind, pg_get_userbyid(c.relowner) AS owner
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'identity' AND c.relkind IN ('r', 'p', 'v', 'm', 'f', 'S')
UNION ALL
SELECT t.typname, 'type', pg_get_userbyid(t.typowner)
FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
WHERE n.nspname = 'identity' AND t.typtype IN ('e', 'd', 'r')
ORDER BY 1;

\echo '-- Role check (expect: no superuser/createdb/createrole/bypassrls, member of nothing):'
SELECT rolsuper, rolcreatedb, rolcreaterole, rolbypassrls,
       (SELECT count(*) FROM pg_auth_members m WHERE m.member = r.oid) AS member_of
FROM pg_roles r WHERE rolname = 'svc_identity_app';

\echo '-- Other schemas svc_identity_app can use (expect zero rows):'
SELECT nspname FROM pg_namespace
WHERE nspname NOT IN ('identity', 'public', 'information_schema') AND nspname !~ '^pg_'
  AND (has_schema_privilege('svc_identity_app', oid, 'USAGE')
       OR has_schema_privilege('svc_identity_app', oid, 'CREATE'));

\echo '-- CREATE on public for svc_identity_app (expect f):'
SELECT has_schema_privilege('svc_identity_app', 'public', 'CREATE') AS can_create_in_public;

\echo '-- Now set the new password (openssl rand -hex 24):'
\password svc_identity_app
