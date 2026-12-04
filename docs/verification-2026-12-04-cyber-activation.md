# Cyber Lab chat activation — December 4, 2026

## Scope

Enable owner-only Cyber Lab chat, evidence continuity, and project context after privacy acceptance.
Keep device execution, background jobs, artifact persistence, and general Labs disabled.
Owner sign-in, password unlock, explicit Turn ON, same-origin checks, and the 30-minute idle lock remain required.

## Database protection

Applied hosted migration `20261204055316_chat_privacy_activation` to the existing Supabase project.
The CLI-generated local scaffold was aligned with the hosted version after application.
No application rows were deleted or rewritten by the migration.

- Conversations: authenticated owner-only SELECT/INSERT/UPDATE/DELETE, with both old- and new-row checks.
- Messages: access requires ownership of their parent conversation; cross-account reparenting is denied.
- Message feedback: private to the conversation owner.
- Nine internal learning/monitoring tables: RLS enabled, no browser grants; private server callers use service credentials without anonymous fallback.
- Page views: bounded insert-only access; no public row reads, account impersonation, updates, deletes, or truncation.
- Visitor count: server-only, security-invoker aggregate; HTTP response contains only the count. Browser deduplication uses local storage, not a visitor-record query.

## Verification

- Before fix: transaction fixture failed with “Foreign conversation is visible”; three client/server regression tests failed as expected.
- After fix: `scripts/verify-chat-privacy-transaction.sql` passed against the live database. Synthetic records were rolled back.
- Core project/context/owner transaction passed again: scope separation, revision checks, lock revocation, idle expiry, and stale grants; all changes rolled back.
- 142 offline tests passed, including provider, attachment/photo, artifact, execution, Cyber Lab, and privacy tests.
- Production build passed.
- HTTP smoke passed: 20 native downloads through both chat routes, API/owner/private-resource boundaries, and forged Cyber Lab rejection. External fetches blocked; no paid calls.
- Active Cyber Lab bypasses generic learning/retrieval. Its integration fixture rejects unexpected learning/knowledge network requests.
- Security advisor: zero RLS-disabled errors (previously 13). Sixteen no-policy INFO findings are intentional server-only tables with revoked client grants.
- Health advisor: no issues.

## Remaining notices

Supabase leaked-password protection is still disabled; this is separate account hardening, not a removed Cyber Lab owner check.
Existing feedback-table performance notices (one FK index, two auth initplan warnings) and unused-index notices remain outside this activation change.
No claim is made that all application security risks or historical shared-learning data have been audited.

## Rollback

If activation fails, set only `SVANSAI_ADMIN_CYBER_MODE_ENABLED=0` and redeploy.
Do not disable RLS or restore anonymous table grants. Keep the visitor-count endpoint and server-only knowledge adapter when reverting unrelated features.

## Deployment

Published application commit `0491a3b5d3276de4397f341e7e54c1d0276386d4`.
Merged only `SVANSAI_ADMIN_CYBER_MODE_ENABLED=1` into existing Render environment variables (replace=false).
The code push used [skip render] so the configuration update produced one controlled deployment.
Render deployment `dep-dc95b28m7kps73fdphtg` reached live at 2026-12-04T05:56:13Z with that exact commit.

Live checks passed:

- Homepage HTTP 200.
- Owner status reports featureEnabled=true, while anonymous owner=false and unlocked=false.
- Readiness HTTP 200; owner configuration and all seven Cyber core tables reachable.
- Isolated execution remains unavailable; real-device adapter remains unimplemented.
- Visitor endpoint HTTP 200 with only the aggregate count (296 at verification).
- Anonymous project, jobs, and Labs requests rejected with 401.
- Forged Cyber chat and mode requests rejected with 403, no owner cookie issued.
- Anonymous direct REST reads of all 13 protected tables rejected; PostgreSQL permission code 42501 confirmed, not an invalid-key error.
- No retained privacy/core test conversations or visitor fixtures.

The owner must unlock and choose Turn ON in their own browser; no owner password or browser session is collected by this verification.
