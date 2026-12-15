# Feature Specification: Run the identity service in the dev environment

**Feature Branch**: `004-svc-identity-dev-deploy` (in `ipx-specs`; the deployment change itself goes on
a branch in `ipxos-ai/ipx-cd`)

**Created**: 2026-12-02

**Status**: Delivered to dev 2026-12-10, with follow-ups (tasks.md, "Follow-ups")

**Input**: User description: "I am taking over from Graeme, so let's work on the spec for this one":
IPX-9499, deploy svc-identity to dev, taken over from Graeme Kelly with its agreed scope and design.
Scope addition (2026-12-02): "I will take over all blockers as well. If some I can't do, I will
delegate it to people who have access to necessary platforms". The developer now also owns IPX-10627
and the dev half of IPX-9497.

**Linear**: [IPX-9499](https://linear.app/ipxos-ai/issue/IPX-9499) · **Canon**: TRU.IAM.R66,
TRU.IAM.R68 (network half only) · **Design record**: svc-identity ADR-0002, the IPX-9499 sequences,
observability spec and topology map in `ipxos-ai/svc-identity/docs/`, and the LLD
`ipx-cd/docs/services/svc-identity.md`

**Discuss step (Constitution II)**: done by the previous owner on 2026-11-12. Its decisions are in
ADR-0002 (merged in svc-identity PR #3) and in the LLD review dated 2026-11-12. This spec builds on
those decisions and does not reopen them.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The shared dev platforms are ready for the identity service (Priority: P1)

Before any deployment change is merged, the identity service gets three things in the shared dev
platforms. First, its own area in the shared dev database, with a low-privilege role that can reach
only that area. Second, its folder in the secrets manager, holding the database address, the issuer
and the intended recipient. Third, its error-tracking project. The developer does each of these, or
hands it to someone with access to that platform. The issuer and intended recipient come from the dev
identity provider tenant (the dev half of IPX-9497, tracked in spec 001).

**Why this priority**: Nothing else can start without this. The deployment's secret connection is
created even while the service is switched off, so a missing folder could degrade the whole shared
dev environment (IPX-10627).

**Independent Test**: Connect with the new role and confirm it can query its own area and cannot
reach any other service's area. Confirm the secrets folder holds the three settings, and that its
issuer matches the dev tenant's published issuer exactly. Confirm the error-tracking project exists.

**Acceptance Scenarios**:

1. **Given** the database role and area exist, **When** a connection is made with that role, **Then**
   it can run a trivial query in its own area and is refused access to every other service's area.
2. **Given** the dev identity provider tenant is set up (IPX-9497 dev half), **When** the secrets
   folder is inspected, **Then** it holds the database address naming exactly the identity area, and
   an issuer and intended recipient that match the tenant's published values character for character.
   It holds no client credentials.
3. **Given** the error-tracking project exists, **When** its reporting address is recorded, **Then**
   it is available for the deployment configuration and recorded on the ticket.
4. **Given** a step was delegated, **When** it is complete, **Then** the ticket records who did it
   and when, and the developer has verified the result against these scenarios.

---

### User Story 2 - The Ops Portal in dev can turn a signed-in operator into a platform user (Priority: P1)

The identity service (svc-identity, built in IPX-9498) runs in the shared dev environment. When the
Ops Portal's server presents a signed-in operator's proof of identity, the service answers with that
operator's platform user ID. It creates the user on the first call and returns the same user on every
later call.

**Why this priority**: The Ops Portal's switch to the new sign-in (IPX-9500) cannot be tried in dev
until the identity service is reachable there. This is the purpose of the ticket.

**Independent Test**: From the Ops Portal's server in dev, send a dev operator's proof of identity
addressed to the identity service, twice. The first call reports a new platform user and the second
reports the same user as existing.

**Acceptance Scenarios**:

1. **Given** the service is running in dev and the operator has never been seen, **When** the Ops
   Portal's server sends the operator's proof of identity, **Then** the service creates one platform
   user and reports it as new.
2. **Given** the same operator, **When** a second call is made, **Then** the service reports the same
   platform user ID as existing and creates nothing.
3. **Given** the service is running, **When** its health is checked, **Then** it reports alive and
   ready, and the dev environment's deployment tool shows the environment as in sync and healthy.

---

### User Story 3 - The service's data store is prepared before the service takes traffic (Priority: P1)

Before the service is switched on, a one-off, operator-triggered step creates the service's tables in
its own area of the shared dev database. The service never changes the database structure itself.
It is switched on only after that step has succeeded, and the step is then disarmed.

**Why this priority**: If the service starts against a database without its tables, every request
fails. A failed or interrupted structure change is the hardest thing to recover in this rollout, so
it must happen alone and on purpose (ADR-0002 decision 1).

**Independent Test**: Run the preparation step alone, while the service is still switched off. It
records the service's single initial structure change as complete, and running it a second time
changes nothing.

**Acceptance Scenarios**:

1. **Given** the service is switched off and its database area is empty, **When** the preparation
   step runs, **Then** it finishes successfully and records the initial structure change as complete.
2. **Given** the preparation step's database address names no area, or an area other than the
   identity service's own, **When** it runs, **Then** it stops with a failure before changing
   anything, and the change record is unchanged.
3. **Given** the preparation step has succeeded, **When** the rollout continues, **Then** the step is
   disarmed so it does not run again, and only after that is the service switched on.
4. **Given** the preparation step is interrupted part-way, **When** the operator looks at the change
   record, **Then** the written recovery procedure (runbook R1) tells them how to recover. The
   service stays switched off until recovery is complete.

---

### User Story 4 - Only the Ops Portal is expected to call the service, and other callers are visible (Priority: P2)

The dev environment's network policy names the Ops Portal's server as the identity service's only
expected caller. In this first phase the policy records other callers and blocks nobody, as every
other dev policy does. The service's own check of the proof of identity still applies to every call.

**Why this priority**: This starts the network half of TRU.IAM.R68 and gathers the evidence needed to
start enforcing later (IPX-10628). It does not stop operators signing in, so it ranks below the
service running.

**Independent Test**: Call the service from the Ops Portal's server and from another workload in dev.
Only the second call is recorded as unexpected. Without an operator's proof of identity it is still
refused by the service.

**Acceptance Scenarios**:

1. **Given** the policy is in place, **When** the Ops Portal's server calls the service, **Then** no
   unexpected-caller record is produced.
2. **Given** the policy is in place, **When** any other workload in dev calls the service, **Then**
   one unexpected-caller record names that workload, the call is not blocked by the network, and the
   service refuses it as unauthenticated when no valid proof of identity is presented.
3. **Given** the policy as applied, **When** it is inspected, **Then** it is in record-only mode and
   names exactly one expected caller, the Ops Portal's server.

---

### User Story 5 - An operator can roll out, check and roll back the service safely (Priority: P2)

Whoever does the rollout has three steps to follow: add the service switched off, prepare the data
store, then switch the service on. Each step can be checked on its own before anything goes live, and
the step affects nothing outside the identity service. There is a written way back.

**Why this priority**: The dev environment is shared with every other service. A mistake here can
degrade the whole environment, so every change must be checkable before it lands and limited to the
identity service.

**Independent Test**: Render each change offline and confirm that only identity-service resources
differ from the current dev environment. Then follow the rollback instructions on paper and confirm
they leave the data in place.

**Acceptance Scenarios**:

1. **Given** each of the three changes, **When** it is rendered offline before merge, **Then** it
   renders without error and the only differences are identity-service resources.
2. **Given** the service's secret settings lack the database address or the issuer, **When** the
   service starts (checked in a local or offline run, not by breaking dev), **Then** it refuses to
   start. Its log names the missing setting but never a value, and nothing is written to the database.
3. **Given** the service is live, **When** the operator follows the rollback procedure, **Then** the
   service is switched off by reverting the switch-on change, and its data and tables remain.
4. **Given** the service's design document, **When** the rollout is complete, **Then** it describes
   the deployed state, the rollout order and the rollback procedure.

---

### Edge Cases

- **The secret settings are missing when the service is first added.** The secret connection is
  created even while the service is switched off. A missing secret folder could then degrade the
  whole shared dev environment. So the operator provisioning (IPX-10627) must be finished before the
  first change is merged, not just before switch-on.
- **The pinned image version does not exist.** No copy of the service can start and the environment
  shows as degraded. Each change is checked before merge to confirm that the pinned version has been
  published.
- **The database becomes unreachable after the service is running.** The service reports itself not
  ready and is taken out of rotation, but it is not restarted. Calls in progress get a
  "database unavailable, retry later" answer. The Ops Portal refuses the sign-in rather than letting
  the operator in without a platform user (IPX-9500). This behaviour is proven by IPX-10626's tests,
  not by breaking the shared dev database.
- **The identity provider is unreachable.** The service stays ready and answers "identity provider
  unavailable, retry later". Readiness never depends on the identity provider (ADR-0002 decision 2),
  so all copies are not taken out of rotation together. This is proven by IPX-10626's tests.
- **The stored issuer drifts from the provider's published issuer.** Every call is refused as
  unauthenticated while the service still reports itself healthy. The post-rollout smoke sign-in is
  what catches this, and IPX-9497's issuer check is how it gets fixed.
- **The network policy names the wrong caller.** Nothing is blocked, because the policy is
  record-only. The Ops Portal's own calls then appear as unexpected, and this must be corrected
  before enforcement (IPX-10628).
- **A later image version needs a new structure change.** Automated version bumps must not switch it
  on before the preparation step has run again. The existing image-bump gate for pending changes
  applies.
- **Rolling back to an image older than the current structure.** This may cause errors, so the
  procedure says to switch the service off instead.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The identity service MUST run in the shared dev environment (`dev-ipxosai`), and only
  there. Staging is out of scope (IPX-10629).
- **FR-002**: The service MUST be reachable only from inside the dev environment. It MUST have no
  public route.
- **FR-003**: The service MUST run from a pinned, already-published image version. Each rollout
  change MUST be checked before merge to confirm that version exists.
- **FR-004**: The service's database address, issuer and intended-recipient values MUST come from
  the secrets manager location for the identity service in dev. The deployment configuration MUST
  hold no credential.
- **FR-005**: The service MUST refuse to start when a required secret setting is missing. Its log
  MUST name the setting and never its value, and nothing may be written to the database.
- **FR-006**: The service's tables MUST be created by a separate, operator-armed, one-off preparation
  step. The service MUST never change its database structure on start-up.
- **FR-007**: The preparation step MUST refuse to run, before changing anything, unless its database
  address names exactly one area, the identity service's own.
- **FR-008**: The service MUST be switched on only in a later change than the one that first arms the
  preparation step, and only after that step has succeeded. The step MUST be disarmed afterwards.
- **FR-009**: The service MUST report liveness without depending on anything else. It MUST report
  readiness based on reaching its database only, never on the identity provider.
- **FR-010**: The dev network policy MUST name the Ops Portal's server as the only expected caller, in
  record-only mode, matching every other dev policy. Enforcement is out of scope (IPX-10628).
- **FR-011**: Every rollout change MUST render offline without error, and MUST change only
  identity-service resources in the dev environment and in its operational-jobs area.
- **FR-012**: The rollout MUST happen in three separately reviewed and merged changes, in this order:
  (1) the service added switched off, with its secret connection and the disarmed preparation step;
  (2) the preparation step armed, verified, then disarmed; (3) the service switched on.
- **FR-013**: Operational errors from the running service MUST be reported to the error-tracking
  project for the identity service, tagged as the dev environment.
- **FR-014**: The service's design document in the deployment repository MUST be updated to the
  deployed state, including the rollout order and the rollback procedure (revert the switch-on change;
  the data and tables remain).
- **FR-015**: After switch-on, a smoke sign-in from the Ops Portal's server MUST create a platform
  user on the first call and return the same user on the second.
- **FR-016**: All work MUST be done on branches. Merging into the deployment repository, arming the
  preparation step and switching the service on each need the developer's explicit approval before
  they happen. So does every change to a shared dev platform: the database, the secrets manager, the
  error-tracking tool and the identity provider tenant.
- **FR-017**: Before the first deployment change is merged, the shared dev database MUST have an
  `identity` area and a low-privilege role. The role can use that area and make structure changes
  there only, and cannot reach any other service's area (IPX-10627).
- **FR-018**: Before the first deployment change is merged, the secrets manager MUST hold the identity
  service's dev folder with the database address, the issuer and the intended recipient. The issuer
  MUST equal the dev tenant's published issuer character for character. The folder MUST hold no
  client credentials (IPX-10627, IPX-9497).
- **FR-019**: An error-tracking project for the identity service MUST exist before switch-on. Its
  reporting address MUST be recorded on the ticket (IPX-10627).
- **FR-020**: The dev identity provider tenant MUST be set up and verified to spec 001's checklist
  (its dev tasks) before the issuer and intended recipient are written to the secrets folder. That
  work stays in spec 001 and is not repeated here.
- **FR-021**: Any prerequisite step done by someone else MUST be recorded on its ticket with who did
  it and when, and MUST be verified by the developer against User Story 1 before the rollout
  continues.

### Key Entities

- **Identity service deployment (dev)**: The running service in the dev environment. It has a pinned
  image version, an on/off switch, liveness and readiness checks, and a connection to its secret
  settings.
- **Secret settings (dev)**: The identity service's folder in the secrets manager. It holds the
  database address (naming the `identity` area), the issuer and the intended recipient. Provisioned
  by an operator (IPX-10627, IPX-9497).
- **Preparation step**: The one-off, operator-armed job that applies the service's database structure
  changes. Each run has its own identifier, and it is disarmed after success.
- **Structure change record**: The database's own list of applied structure changes. After this
  feature it lists the single initial change as finished.
- **Network policy entry**: The rule naming the expected caller of the identity service, in
  record-only mode.
- **Database role and area (dev)**: The identity service's own area of the shared dev database and
  the low-privilege role that can reach only it.
- **Error-tracking project**: Where the running service reports operational errors. It has a
  reporting address that goes into the deployment configuration.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After switch-on, the dev environment shows the identity service as healthy and in sync,
  and its alive and ready checks both pass.
- **SC-002**: A smoke sign-in from the Ops Portal's server gets a new platform user on the first call
  and the same user ID on the second. It is run twice, 2 out of 2 calls are correct, and the dev
  targets are met: under 3.5 seconds for the first call and under 0.5 seconds for a returning user.
- **SC-003**: The preparation step finishes successfully before switch-on. The structure change record
  lists exactly one initial change as finished, and the step is disarmed afterwards.
- **SC-004**: Zero unexpected-caller records name the Ops Portal's server. A test call from one other
  workload produces exactly one record that names it, and that call is refused as unauthenticated.
- **SC-005**: Each of the three rollout changes renders offline, and 100% of the resources it changes
  belong to the identity service.
- **SC-006**: No other service in the shared dev environment becomes unhealthy or out of sync because
  of the rollout, at any of the three steps.
- **SC-007**: The two refusal checks are each demonstrated once, in a local or offline run: the
  service refusing to start with a missing secret, and the preparation step refusing a wrong database
  area. Neither is demonstrated by breaking shared dev.
- **SC-008**: All prerequisites pass before the first deployment change merges. The service's role
  reaches its own area and is refused by 100% of the other services' areas it is tried against. All
  3 secret settings are present, and the issuer matches the published issuer exactly. The
  error-tracking project exists.

## Assumptions

- **Ownership**: The developer has taken over IPX-9499 from Graeme Kelly (2026-12-02). Graeme's
  design decisions (ADR-0002, recorded 2026-11-12, with the owner's choices on record-only policy and
  the R68 split) stand as agreed.
- **Prerequisites are in scope, owned by the developer (2026-12-02).**
  - IPX-10627 (dev database role and area, the secrets folder, the error-tracking project) is part
    of this feature as User Story 1. It stays on its own ticket, which is reassigned to the developer.
  - The dev half of IPX-9497 (the dev tenant, then the issuer and intended recipient in the
    secrets) is already assigned to the developer. It is done from spec 001's tasks and verified to
    spec 001's checklist, and this feature waits on it (FR-020). The staging half of IPX-9497 is not
    needed here.
  - Where the developer lacks access to a platform (shared dev database admin, Infisical, Sentry,
    Auth0), the step is delegated to someone who has it, and the developer verifies the result
    (FR-021).
  - IPX-10626 (image publishing and the database-checking readiness) is done.
- **Image**: The pinned version is the svc-identity build published from `main` that includes
  IPX-10626 and the runtime schema fix found during planning (research R1: today's `a2bc94f`
  ignores `?schema=identity` at runtime, so every sign-in would fail in dev). That fix is
  application code, on its own sub-issue of IPX-9499, delivered through `ipx-discuss` and `ipx-fix`
  before the first deployment change merges.
- **Runtime sizing, port and probe timings** are as recorded in the ticket and the LLD (one copy,
  port 4024). They are not restated here.
- **Dev only**: Production-grade service levels, golden-signal metrics (LLD §11.2), in-service caller
  identity and enforcement of the network policy (IPX-10628) are out of scope.
- **Ops Portal sign-in changes** belong to IPX-9500. The smoke sign-in in FR-015 is made from the Ops
  Portal's server workload directly, not through the portal's sign-in.
- **Constitution III** covers application code. This feature changes deployment configuration and
  documentation in `ipx-cd`. No svc-identity application code changes are expected. If one turns out
  to be needed, it goes through `ipx-fix` on its own ticket.
- **Workspace**: The `ipx-cd` change is made in a worktree under `ipx-specs/repos/`, on a branch.
  Nothing is merged or deployed until the developer approves each step (FR-016).
