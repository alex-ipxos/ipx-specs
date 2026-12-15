# Contract: ipx-cd values for svc-identity (dev)

The shape each ipx-cd change must render. Placeholders: `<tag>` is the pinned short SHA (research
R3), `<dsn>` is the Sentry DSN from IPX-10627, and `<runId>` is a fresh `YYYYMMDD-NNN`.

## Change 1: declared, disabled, with secret connection, Job catalog and AUDIT policy

`dev-ipxosai-services/values-dev.yaml`, under `infisicalSecrets`:

```yaml
  infisical-svc-identity:
    secretsPath: /svc-identity
    envSlug: dev
    k8sSecretName: svc-identity-secrets
```

`dev-ipxosai-services/values-dev.yaml`, under `services`:

```yaml
  svc-identity:
    # Enable only after job-migrate-identity has applied every migration in the pinned image
    # (svc-identity ADR-0002 decision 1).
    enabled: false
    type: deployment
    replicas: 1
    image:
      repository: svc-identity
      tag: "<tag>"
    service:
      type: ClusterIP
      port: 4024
      targetPort: 4024
    virtualService:
      enabled: false
    env:
      ENVIRONMENT: development
      PORT: "4024"
      LOG_LEVEL: info
      SENTRY_DSN: "<dsn>"
      SENTRY_ENVIRONMENT: ipx-dev
    envFrom:
      - secretRef:
          name: svc-identity-secrets
    resources:
      requests: {cpu: 100m, memory: 256Mi}
      limits: {cpu: 1, memory: 512Mi}
    healthcheck:
      liveness:  {path: /health, port: 4024, initialDelaySeconds: 30, periodSeconds: 15, timeoutSeconds: 5, failureThreshold: 5}
      readiness: {path: /ready,  port: 4024, initialDelaySeconds: 15, periodSeconds: 10, timeoutSeconds: 5, failureThreshold: 5}
```

`dev-ipxosai-services/values-dev-ops-jobs.yaml`, under `services`: `job-migrate-identity`, a copy of
`job-migrate-crm-factory` with `enabled: false`, `imageRef: svc-identity`,
`envFrom: svc-identity-secrets`, the guard value `identity` and the breadcrumb
`DATABASE_PREFLIGHT connectivity=ok schema=identity`. The guard must:

- parse `DATABASE_URL` as a URL with the protocol `postgres:` or `postgresql:` and a host;
- require `searchParams.getAll('schema')` to be exactly `['identity']`;
- run before `prisma db execute` and before `prisma migrate deploy`.

`dev-ipxosai-services/templates/authorizationpolicy.yaml`, inside the `authorizationPolicies.enabled`
block:

```yaml
# --- svc-identity: ipx-ops server only, never the gateway (ADR-0002 decision 4) ---
# AUDIT like every policy here. The flip to ALLOW is IPX-10628.
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: svc-identity-ingress
  namespace: {{ $ns }}
spec:
  action: AUDIT
  selector:
    matchLabels:
      app: svc-identity
  rules:
    - from:
        - source:
            principals:
              - "cluster.local/ns/{{ $ns }}/sa/web-ipx-ops"
```

`docs/services/svc-identity.md`: §4 (image), §5 (principal, AUDIT) and §8 (values and Infisical
keys) are updated.

**Render must show, as the only differences from `origin/main`**:
- workload chain: `InfisicalSecret/infisical-svc-identity` and
  `AuthorizationPolicy/svc-identity-ingress`, and no Deployment, because the service is disabled;
- ops chain: nothing, because the Job is disabled.

## Change 2a: arm the migration

`dev-ipxosai-services/values-dev-ops-run.yaml`:

```yaml
  job-migrate-identity:
    enabled: true
    runId: "<runId>"
```

**The ops chain render must show** one `Job/job-migrate-identity-<runId>` and no other enabled Job.

## Change 2b: disarm

Set `enabled: false` and keep the `runId`. No values comment records the run (ipx-cd `CLAUDE.md`:
comments stay durable); the result (exit 0, Argo Healthy at `<sha>`) goes in the PR body and on
IPX-9499.

## Change 3: switch on

`values-dev.yaml`: set `services.svc-identity.enabled: true`. The stanza comment stays durable
(what gates enabling); the migration runId and result go in the PR body. `docs/services/svc-identity.md` §1, §7.3, §10, §11 and §14 move to the
deployed state, §17 gets the rollback procedure, and Appendix B is updated.

**The workload chain render must show** only `Deployment/svc-identity`, `Service/svc-identity` and
`ServiceAccount/svc-identity` (plus a PodDisruptionBudget or ServiceMonitor if the chart's defaults
emit them for this service).

## Never

- `enabled: true` on the Deployment in the same change that first arms `job-migrate-identity`.
- `IDENTITY_ISSUER`, `IDENTITY_AUDIENCE`, `DATABASE_URL` or any credential in values.
- A VirtualService for svc-identity.
- The gateway principal in `svc-identity-ingress`.
