# Specs by domain

Each feature lives at `specs/<domain>/<NNN>-<short-name>/` (constitution, "Specification Layout").
Feature numbers are unique across all domains. Add a domain here in the same change that creates its
folder.

## `auth`: authentication and identity

Auth0 tenants and Actions, `svc-identity`, operator sign-in to the ops portal. Canon: `TRU.IAM`.

| Feature | Linear | Summary |
|---------|--------|---------|
| [001-ops-auth0-tenants](auth/001-ops-auth0-tenants/spec.md) | IPX-9497 | Auth0 tenants for the ops portal and the `@ipxos.ai` domain restriction Action |
| [002-svc-identity](auth/002-svc-identity/README.md) | IPX-9498 | `svc-identity`: verifies tokens and resolves the platform user |
| [003-ops-portal-auth0](auth/003-ops-portal-auth0/spec.md) | IPX-9500 | Ops portal sign-in on Auth0 (in progress, on branch `003-ops-portal-auth0`) |
| [004-svc-identity-dev-deploy](auth/004-svc-identity-dev-deploy/README.md) | IPX-9499 | `svc-identity` deployed to dev |
