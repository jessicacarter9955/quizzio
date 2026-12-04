create schema radiology_trivia;
revoke all on schema radiology_trivia from public,anon,authenticated;
create table radiology_trivia.group_quizzes(id uuid primary key default gen_random_uuid(),host uuid not null,title text not null check(length(title) between 1 and 100),questions jsonb not null,seconds integer not null check(seconds between 5 and 300),capacity integer not null check(capacity between 2 and 100),created_at timestamptz not null default now(),expires_at timestamptz not null default now()+interval '7 days');
create table radiology_trivia.group_players(quiz_id uuid not null references radiology_trivia.group_quizzes(id) on delete cascade,player uuid not null,joined_at timestamptz not null default now(),idx integer not null default 0,started_at timestamptz,score integer not null default 0,elapsed_ms bigint not null default 0,done bool not null default false,primary key(quiz_id,player));
create table radiology_trivia.group_invites(id uuid primary key default gen_random_uuid(),quiz_id uuid not null references radiology_trivia.group_quizzes(id) on delete cascade,label text not null check(length(label) between 1 and 80),created_at timestamptz not null default now(),accepted_by uuid,accepted_at timestamptz,unique(quiz_id,accepted_by));
alter table radiology_trivia.group_quizzes enable row level security;
alter table radiology_trivia.group_players enable row level security;
alter table radiology_trivia.group_invites enable row level security;
revoke all on all tables in schema radiology_trivia from public,anon,authenticated;
grant usage on schema radiology_trivia to authenticated;
CREATE OR REPLACE FUNCTION radiology_trivia.group_play(op text, mid uuid DEFAULT NULL::uuid, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); m radiology_trivia.group_quizzes%rowtype; t radiology_trivia.group_players%rowtype; q jsonb; n int; ms bigint; a int; stamp timestamptz; ranking jsonb; joined int; completed int;
begin
 if u is null then raise exception 'Authentication required';end if;
 if op='create' then
 if jsonb_typeof(payload->'questions') is distinct from 'array' or octet_length(payload::text)>250000 then raise exception 'Invalid pack';end if;
 n:=jsonb_array_length(payload->'questions');if n not between 1 and 100 then raise exception 'Invalid pack size';end if;
 for q in select value from jsonb_array_elements(payload->'questions') loop
 if jsonb_typeof(q->'question') is distinct from 'string' or length(q->>'question') not between 1 and 2000 or not coalesce(q->>'correct_option' in ('A','B','C','D'),false) or exists(select 1 from unnest(array['option_a','option_b']) as k where jsonb_typeof(q->k) is distinct from 'string' or length(trim(q->>k)) not between 1 and 1000)
 or exists(select 1 from unnest(array['option_c','option_d']) as k where q ? k and q->k <> 'null'::jsonb and (jsonb_typeof(q->k) is distinct from 'string' or length(trim(q->>k)) not between 1 and 1000))
 or (q->>'option_d' is not null and q->>'option_c' is null)
 or nullif(trim(q->>('option_'||lower(q->>'correct_option'))),'') is null
 or (select count(*) from unnest(array['option_a','option_b','option_c','option_d']) as k where q->>k is not null) <> (select count(distinct lower(trim(q->>k))) from unnest(array['option_a','option_b','option_c','option_d']) as k where q->>k is not null) then raise exception 'Invalid question';end if;end loop;
 if (select count(*) from radiology_trivia.group_quizzes where host=u and created_at>now()-interval '1 hour')>=20 then raise exception 'Too many groups';end if;
 insert into radiology_trivia.group_quizzes(host,title,questions,seconds,capacity) values(u,coalesce(nullif(trim(payload->>'title'),''),'Radiology challenge'),payload->'questions',(payload->>'seconds')::int,coalesce((payload->>'capacity')::int,30)) returning * into m;
 insert into radiology_trivia.group_players(quiz_id,player) values(m.id,u);
 return jsonb_build_object('id',m.id,'seconds',m.seconds,'title',m.title,'total',n,'joined',1,'completed',0,'done',false,'capacity',m.capacity);
 end if;
 select * into m from radiology_trivia.group_quizzes where id=mid for update;
 if not found then raise exception 'Challenge unavailable';end if;
 if op='join' and not exists(select 1 from radiology_trivia.group_players where quiz_id=mid and player=u) then
 if m.expires_at<clock_timestamp() or (select count(*) from radiology_trivia.group_players where quiz_id=mid)>=m.capacity then raise exception 'Challenge closed or full';end if;
 insert into radiology_trivia.group_players(quiz_id,player) values(mid,u);
 end if;
 select * into t from radiology_trivia.group_players where quiz_id=mid and player=u for update;
 if not found then raise exception 'Challenge unavailable';end if;
 stamp:=clock_timestamp();n:=jsonb_array_length(m.questions);
 if op in ('question','answer') and m.expires_at<stamp then raise exception 'Challenge expired';end if;
 if op='answer' then
 if t.done or t.started_at is null or (payload->>'index')::int is distinct from t.idx then raise exception 'Invalid turn';end if;
 ms:=greatest(0,floor(extract(epoch from stamp-t.started_at)*1000)::bigint);a:=(payload->>'choice')::int;
 if a is null or a not between -1 and 3 or (a>=0 and nullif(trim(m.questions->t.idx->>('option_'||substring('abcd' from a+1 for 1))),'') is null) then raise exception 'Invalid answer';end if;
 update radiology_trivia.group_players set idx=idx+1,started_at=null,score=score+case when ms<=m.seconds*1000 and a>=0 and (m.questions->t.idx->>'correct_option')=substring('ABCD' from a+1 for 1) then 1 else 0 end,elapsed_ms=elapsed_ms+case when a=-1 then m.seconds*1000 else least(ms,m.seconds*1000) end,done=(idx+1=n) where quiz_id=mid and player=u returning * into t;
 elsif op='question' and not t.done then
 if t.started_at is null then update radiology_trivia.group_players set started_at=stamp where quiz_id=mid and player=u returning * into t;end if;
 q:=m.questions->t.idx;
 return jsonb_build_object('id',m.id,'index',t.idx,'total',n,'seconds',m.seconds,'remaining_ms',greatest(0,m.seconds*1000-floor(extract(epoch from stamp-t.started_at)*1000)::bigint),'question',jsonb_build_object('question',q->'question','option_a',q->'option_a','option_b',q->'option_b','option_c',q->'option_c','option_d',q->'option_d'));
 elsif op not in ('status','join','question','answer') then raise exception 'Invalid action';end if;
 select count(*),count(*) filter(where done) into joined,completed from radiology_trivia.group_players where quiz_id=mid;
 select coalesce(jsonb_agg(to_jsonb(r) order by r.rank,r.player_code),'[]'::jsonb) into ranking from (select rank() over(order by score desc,elapsed_ms asc) as rank,substr(md5(mid::text||player::text),1,8) as player_code,player=u as you,score,elapsed_ms from radiology_trivia.group_players where quiz_id=mid and done) r;
 return jsonb_build_object('id',m.id,'title',m.title,'total',n,'seconds',m.seconds,'done',t.done,'index',t.idx,'joined',joined,'completed',completed,'capacity',m.capacity,'expires_at',m.expires_at,'results',ranking);
end $function$;

CREATE OR REPLACE FUNCTION radiology_trivia.group_lobby(op text, mid uuid DEFAULT NULL::uuid, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); m radiology_trivia.group_quizzes%rowtype; i radiology_trivia.group_invites%rowtype; v_id uuid; v_label text; base jsonb; roster jsonb; invites jsonb; groups jsonb;
begin
 if u is null then raise exception 'Authentication required';end if;
 if op='list' then
 select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into groups from (select q.id,q.title,q.created_at,q.expires_at,q.host=u as host,p.done,p.idx,jsonb_array_length(q.questions) as total,(select count(*) from radiology_trivia.group_players k where k.quiz_id=q.id) as joined,(select count(*) from radiology_trivia.group_players k where k.quiz_id=q.id and k.done) as completed from radiology_trivia.group_players p join radiology_trivia.group_quizzes q on q.id=p.quiz_id where p.player=u order by q.created_at desc limit 100) x;
 return jsonb_build_object('groups',groups);
 end if;
 if op='accept' or op='preview_invite' then
 select * into i from radiology_trivia.group_invites where id=mid;
 if not found or (i.accepted_by is not null and i.accepted_by<>u) then raise exception 'Invitation unavailable';end if;
 v_id:=i.quiz_id;
 else v_id:=mid;end if;
 select * into m from radiology_trivia.group_quizzes where id=v_id for update;
 if not found then raise exception 'Challenge unavailable';end if;
 if op in ('preview','preview_invite') then
 if m.expires_at<clock_timestamp() then raise exception 'Challenge expired';end if;
 return jsonb_build_object('id',m.id,'title',m.title,'total',jsonb_array_length(m.questions),'seconds',m.seconds,'capacity',m.capacity,'expires_at',m.expires_at,'joined',(select count(*) from radiology_trivia.group_players where quiz_id=m.id));
 end if;
 if op='accept' then
 select * into i from radiology_trivia.group_invites where id=mid for update;
 if i.accepted_by is not null and i.accepted_by<>u then raise exception 'Invitation unavailable';end if;
 if u=m.host then raise exception 'Host cannot accept an invitation';end if;
 if exists(select 1 from radiology_trivia.group_invites k where k.quiz_id=m.id and k.accepted_by=u and k.id<>i.id) then raise exception 'Already accepted another invitation';end if;
 perform radiology_trivia.group_play('join',m.id);
 update radiology_trivia.group_invites set accepted_by=u,accepted_at=coalesce(accepted_at,now()) where id=i.id;
 elsif op='invite' then
 if u<>m.host then raise exception 'Host only';end if;
 if m.expires_at<clock_timestamp() then raise exception 'Challenge expired';end if;
 v_label:=trim(payload->>'label');
 if v_label is null or length(v_label) not between 1 and 80 then raise exception 'Invalid invitation label';end if;
 if (select count(*) from radiology_trivia.group_invites where quiz_id=m.id)>=100 then raise exception 'Invitation limit';end if;
 insert into radiology_trivia.group_invites(quiz_id,label) values(m.id,v_label) returning * into i;
 return jsonb_build_object('invite_id',i.id,'label',i.label);
 elsif op<>'status' then raise exception 'Invalid action';end if;
 if not exists(select 1 from radiology_trivia.group_players where quiz_id=m.id and player=u) then raise exception 'Challenge unavailable';end if;
 base:=radiology_trivia.group_play('status',m.id);
 select coalesce(jsonb_agg(to_jsonb(r) order by r.joined_at),'[]'::jsonb) into roster from (select substr(md5(m.id::text||p.player::text),1,8) as player_code,p.player=u as you,p.player=m.host as host,coalesce(k.label,case when p.player=m.host then 'Host' else 'Student '||substr(md5(m.id::text||p.player::text),1,8) end) as name,p.joined_at,p.idx as answered,case when p.done then 'completed' when p.idx>0 or p.started_at is not null then 'in_progress' else 'accepted' end as status,case when p.done then p.score end as score,case when p.done then p.elapsed_ms end as elapsed_ms from radiology_trivia.group_players p left join radiology_trivia.group_invites k on k.quiz_id=p.quiz_id and k.accepted_by=p.player where p.quiz_id=m.id) r;
 if u=m.host then select coalesce(jsonb_agg(jsonb_build_object('id',k.id,'label',k.label,'status',case when k.accepted_by is null then 'pending' else 'accepted' end,'created_at',k.created_at) order by k.created_at),'[]'::jsonb) into invites from radiology_trivia.group_invites k where k.quiz_id=m.id;else invites:='[]'::jsonb;end if;
 return base||jsonb_build_object('host',u=m.host,'participants',roster,'invites',invites);
end $function$;

CREATE OR REPLACE FUNCTION public.radiology_trivia_group_play(op text, mid uuid DEFAULT NULL::uuid, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select radiology_trivia.group_play(op,mid,payload)$function$;

CREATE OR REPLACE FUNCTION public.radiology_trivia_group_lobby(op text, mid uuid DEFAULT NULL::uuid, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select radiology_trivia.group_lobby(op,mid,payload)$function$;
revoke all on function radiology_trivia.group_lobby(text,uuid,jsonb) from public,anon,authenticated;
grant execute on function radiology_trivia.group_lobby(text,uuid,jsonb) to authenticated;
revoke all on function radiology_trivia.group_play(text,uuid,jsonb) from public,anon,authenticated;
grant execute on function radiology_trivia.group_play(text,uuid,jsonb) to authenticated;
revoke all on function public.radiology_trivia_group_lobby(text,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.radiology_trivia_group_lobby(text,uuid,jsonb) to authenticated;
revoke all on function public.radiology_trivia_group_play(text,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.radiology_trivia_group_play(text,uuid,jsonb) to authenticated;