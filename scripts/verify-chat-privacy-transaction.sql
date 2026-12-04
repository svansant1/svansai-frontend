-- Synthetic identities and records only. Always execute the entire file, including ROLLBACK.
begin;
do $test$
declare
  u uuid := gen_random_uuid(); stranger uuid := gen_random_uuid();
  own_chat uuid := gen_random_uuid(); other_chat uuid := gen_random_uuid();
  own_message uuid := gen_random_uuid(); other_message uuid := gen_random_uuid();
  feedback_id uuid := gen_random_uuid(); n bigint; denied boolean; t text;
begin
  insert into public.conversations(id,user_id,title)
    values(own_chat,u,'__privacy_fixture__'),(other_chat,stranger,'__privacy_fixture__');
  insert into public.conversation_messages(id,conversation_id,role,content)
    values(own_message,own_chat,'user','fixture'),(other_message,other_chat,'user','fixture');
  perform set_config('request.jwt.claim.sub',u::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;

  insert into public.conversations(user_id,title) values(u,'__privacy_new_chat__');
  get diagnostics n = row_count;
  if n<>1 then raise exception 'Own conversation creation failed'; end if;

  select count(*) into n from public.conversations where id=other_chat;
  if n<>0 then raise exception 'Foreign conversation is visible'; end if;
  select count(*) into n from public.conversation_messages where id=other_message;
  if n<>0 then raise exception 'Foreign message is visible'; end if;
  select count(*) into n from public.conversations where id=own_chat;
  if n<>1 then raise exception 'Own conversation missing'; end if;
  select count(*) into n from public.conversation_messages where id=own_message;
  if n<>1 then raise exception 'Own message missing'; end if;

  insert into public.conversation_messages(conversation_id,role,content) values(own_chat,'assistant','fixture reply');
  update public.conversations set title='__privacy_updated__' where id=own_chat;
  get diagnostics n = row_count;
  if n<>1 then raise exception 'Own chat update failed'; end if;
  update public.conversation_messages set content='updated' where id=own_message;
  get diagnostics n = row_count;
  if n<>1 then raise exception 'Own message update failed'; end if;
  update public.conversations set title='forbidden' where id=other_chat;
  get diagnostics n = row_count;
  if n<>0 then raise exception 'Foreign chat update succeeded'; end if;
  update public.conversation_messages set content='forbidden' where id=other_message;
  get diagnostics n = row_count;
  if n<>0 then raise exception 'Foreign message update succeeded'; end if;
  delete from public.conversation_messages where id=other_message;
  get diagnostics n = row_count;
  if n<>0 then raise exception 'Foreign message delete succeeded'; end if;
  delete from public.conversations where id=other_chat;
  get diagnostics n = row_count;
  if n<>0 then raise exception 'Foreign chat delete succeeded'; end if;

  denied := false;
  begin insert into public.conversations(user_id,title) values(stranger,'forbidden');
  exception when insufficient_privilege then denied := true; end;
  if not denied then raise exception 'Foreign chat insert succeeded'; end if;
  denied := false;
  begin insert into public.conversation_messages(conversation_id,role,content) values(other_chat,'user','forbidden');
  exception when insufficient_privilege then denied := true; end;
  if not denied then raise exception 'Foreign message insert succeeded'; end if;
  denied := false;
  begin update public.conversations set user_id=stranger where id=own_chat;
  exception when insufficient_privilege then denied := true; end;
  if not denied then raise exception 'Ownership reassignment succeeded'; end if;
  denied := false;
  begin update public.conversation_messages set conversation_id=other_chat where id=own_message;
  exception when insufficient_privilege then denied := true; end;
  if not denied then raise exception 'Foreign message reparent succeeded'; end if;

  insert into public.message_feedback(id,conversation_id,message_index,vote,user_id)
    values(feedback_id,own_chat,0,'up',u);
  denied := false;
  begin insert into public.message_feedback(conversation_id,message_index,vote,user_id) values(other_chat,0,'up',u);
  exception when insufficient_privilege then denied := true; end;
  if not denied then raise exception 'Foreign feedback accepted'; end if;
  perform set_config('request.jwt.claim.sub',stranger::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',stranger,'role','authenticated')::text,true);
  select count(*) into n from public.message_feedback where id=feedback_id;
  if n<>0 then raise exception 'Foreign feedback visible'; end if;
  perform set_config('request.jwt.claim.sub',u::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  select count(*) into n from public.message_feedback where id=feedback_id;
  if n<>1 then raise exception 'Own feedback missing'; end if;
  delete from public.message_feedback where id=feedback_id;
  delete from public.conversations where id=own_chat;
  select count(*) into n from public.conversation_messages where conversation_id=own_chat;
  if n<>0 then raise exception 'Own conversation cascade failed'; end if;

  set local role anon;
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  foreach t in array array['conversations','conversation_messages','message_feedback','page_views',
    'sv_weaknesses','sv_candidates','sv_instructions','sv_monitor_log','learned_knowledge','learning_queue','knowledge_entries','query_logs','knowledge']
  loop
    if has_table_privilege('anon','public.'||t,'SELECT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER') then
      raise exception 'Anonymous privileges remain on %',t;
    end if;
    if t <> 'page_views' and has_table_privilege('anon','public.'||t,'INSERT') then raise exception 'Anonymous insert remains on %',t; end if;
    if has_table_privilege('authenticated','public.'||t,'TRUNCATE,REFERENCES,TRIGGER') then raise exception 'Unsafe privileges on %',t; end if;
    if t not in ('conversations','conversation_messages','message_feedback','page_views') and
      has_table_privilege('authenticated','public.'||t,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'Private table exposed: %',t; end if;
  end loop;
  insert into public.page_views(path,session_id,visitor_id,user_id) values('/','__fixture__','__fixture__',null);
  denied := false;
  begin insert into public.page_views(path,session_id,user_id) values('/','__fixture__',u);
  exception when insufficient_privilege then denied := true; end;
  if not denied then raise exception 'Anonymous impersonation allowed'; end if;
  if has_function_privilege('anon','public.sv_public_visitor_count()','EXECUTE') or
     has_function_privilege('authenticated','public.sv_public_visitor_count()','EXECUTE') then
    raise exception 'Server-only aggregate directly callable';
  end if;
  set local role service_role;
  n := public.sv_public_visitor_count();
  if n < 1 then raise exception 'Aggregate unavailable to server'; end if;
  reset role;
end $test$;
rollback;
select 'chat privacy transaction passed; all fixtures rolled back' as result;
