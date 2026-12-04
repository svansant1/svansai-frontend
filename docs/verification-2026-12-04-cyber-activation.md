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

Pending: publish reviewed code, merge only the Cyber Lab feature flag into Render configuration, verify the resulting live commit and anonymous denial.
The owner must unlock and choose Turn ON in their own browser; no owner password or browser session is collected by this verification.
