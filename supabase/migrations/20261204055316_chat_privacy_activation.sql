-- Hosted migration version aligned after successful MCP application.
-- Protect existing data in place: no rows are deleted or rewritten.
-- Server-only tables deliberately have no client policies.
set lock_timeout = '5s';
set statement_timeout = '30s';

alter table public.sv_weaknesses enable row level security;
revoke all on table public.sv_weaknesses from public, anon, authenticated;
grant all on table public.sv_weaknesses to service_role;

alter table public.sv_candidates enable row level security;
revoke all on table public.sv_candidates from public, anon, authenticated;
grant all on table public.sv_candidates to service_role;

alter table public.sv_instructions enable row level security;
revoke all on table public.sv_instructions from public, anon, authenticated;
grant all on table public.sv_instructions to service_role;

alter table public.sv_monitor_log enable row level security;
revoke all on table public.sv_monitor_log from public, anon, authenticated;
grant all on table public.sv_monitor_log to service_role;

alter table public.learned_knowledge enable row level security;
revoke all on table public.learned_knowledge from public, anon, authenticated;
grant all on table public.learned_knowledge to service_role;

alter table public.learning_queue enable row level security;
revoke all on table public.learning_queue from public, anon, authenticated;
grant all on table public.learning_queue to service_role;

alter table public.knowledge_entries enable row level security;
revoke all on table public.knowledge_entries from public, anon, authenticated;
grant all on table public.knowledge_entries to service_role;

alter table public.query_logs enable row level security;
revoke all on table public.query_logs from public, anon, authenticated;
grant all on table public.query_logs to service_role;

alter table public.knowledge enable row level security;
revoke all on table public.knowledge from public, anon, authenticated;
grant all on table public.knowledge to service_role;

alter table public.conversations enable row level security;
revoke all on table public.conversations from public, anon, authenticated;
grant all on table public.conversations to service_role;

alter table public.conversation_messages enable row level security;
revoke all on table public.conversation_messages from public, anon, authenticated;
grant all on table public.conversation_messages to service_role;

alter table public.message_feedback enable row level security;
revoke all on table public.message_feedback from public, anon, authenticated;
grant all on table public.message_feedback to service_role;

alter table public.page_views enable row level security;
revoke all on table public.page_views from public, anon, authenticated;
grant all on table public.page_views to service_role;

grant select, insert, update, delete on public.conversations, public.conversation_messages to authenticated;
grant select, insert, delete on public.message_feedback to authenticated;
grant insert on public.page_views to anon, authenticated;

create policy conversations_own_select on public.conversations for select to authenticated
using (user_id = (select auth.uid()));

create policy conversations_own_insert on public.conversations for insert to authenticated
with check (user_id = (select auth.uid()));

create policy conversations_own_update on public.conversations for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy conversations_own_delete on public.conversations for delete to authenticated
using (user_id = (select auth.uid()));

create policy conversation_messages_own_select on public.conversation_messages for select to authenticated
using (exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy conversation_messages_own_insert on public.conversation_messages for insert to authenticated
with check (exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy conversation_messages_own_update on public.conversation_messages for update to authenticated
using (exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())))
with check (exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy conversation_messages_own_delete on public.conversation_messages for delete to authenticated
using (exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy message_feedback_own_select on public.message_feedback for select to authenticated
using (user_id = (select auth.uid()) and exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy message_feedback_own_insert on public.message_feedback for insert to authenticated
with check (user_id = (select auth.uid()) and exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy message_feedback_own_delete on public.message_feedback for delete to authenticated
using (user_id = (select auth.uid()) and exists (select 1 from public.conversations c where c.id = conversation_id and c.user_id = (select auth.uid())));

create policy page_views_insert_only on public.page_views for insert to anon, authenticated
with check (
  (user_id is null or user_id = (select auth.uid()))
  and length(path) between 1 and 2048
  and length(session_id) between 1 and 256
  and (visitor_id is null or length(visitor_id) between 1 and 256)
  and (user_agent is null or length(user_agent) <= 2048)
);
-- The HTTP endpoint exposes ONLY this integer; tracking rows remain private.
create function public.sv_public_visitor_count()
returns bigint language sql stable security invoker
set search_path = pg_catalog, public
as $count$
  select case when count(visitor_id)>0 then count(distinct visitor_id) else count(*) end
  from public.page_views;
$count$;
revoke all on function public.sv_public_visitor_count() from public, anon, authenticated;
grant execute on function public.sv_public_visitor_count() to service_role;
