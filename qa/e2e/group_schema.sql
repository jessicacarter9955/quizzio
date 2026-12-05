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
create table radiology_trivia.matches(id uuid primary key default gen_random_uuid(),host uuid not null,guest uuid,questions jsonb not null,seconds int not null,created_at timestamptz not null default now(),expires_at timestamptz not null default now()+interval '7 days');
create table radiology_trivia.turns(match_id uuid not null references radiology_trivia.matches(id),player uuid not null,idx int not null default 0,started_at timestamptz,score int not null default 0,elapsed_ms bigint not null default 0,done boolean not null default false,primary key(match_id,player));
create table radiology_trivia.progress_backups(player uuid primary key references auth.users(id),revision bigint not null default 1,snapshot jsonb not null,updated_at timestamptz not null default now());
create table radiology_trivia.student_profiles(player uuid primary key references auth.users(id),display_name text not null,avatar_png text,updated_at timestamptz not null default now());
create table radiology_trivia.invitation_aliases(code text primary key default substring(replace(gen_random_uuid()::text,'-','') from 1 for 24),kind text not null,target uuid not null,owner uuid not null,expires_at timestamptz not null,unique(kind,target));
alter table radiology_trivia.matches enable row level security;revoke all on radiology_trivia.matches from public,anon,authenticated;
alter table radiology_trivia.turns enable row level security;revoke all on radiology_trivia.turns from public,anon,authenticated;
alter table radiology_trivia.progress_backups enable row level security;revoke all on radiology_trivia.progress_backups from public,anon,authenticated;
alter table radiology_trivia.student_profiles enable row level security;revoke all on radiology_trivia.student_profiles from public,anon,authenticated;
alter table radiology_trivia.invitation_aliases enable row level security;revoke all on radiology_trivia.invitation_aliases from public,anon,authenticated;
CREATE OR REPLACE FUNCTION radiology_trivia.leaderboard(window_days integer DEFAULT 7)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); result jsonb;
begin
 if u is null then raise exception 'Authentication required';end if;
 if window_days not in (0,1,7) or window_days is null then raise exception 'Invalid period';end if;
 select coalesce(jsonb_agg(to_jsonb(r)),'[]'::jsonb) into result from (
 select substr(md5(t.player::text),1,8) as player_code,t.player=u as you,sp.display_name as name,sp.avatar_png as photo,sum(t.score)::int as score,count(*)::int as matches
 from (
 select t.player,t.score,t.elapsed_ms,m.created_at from radiology_trivia.turns t join radiology_trivia.matches m on m.id=t.match_id
 where t.done and m.guest is not null and (select count(*) from radiology_trivia.turns x where x.match_id=m.id and x.done)=2
 union all
 select p.player,p.score,p.elapsed_ms,q.created_at from radiology_trivia.group_players p join radiology_trivia.group_quizzes q on q.id=p.quiz_id
 where p.done and (select count(*) from radiology_trivia.group_players x where x.quiz_id=q.id and x.done)>=2
 ) t left join radiology_trivia.student_profiles sp on sp.player=t.player
 where window_days=0 or t.created_at>=now()-make_interval(days=>window_days)
 group by t.player,sp.display_name,sp.avatar_png order by sum(t.score) desc,sum(t.elapsed_ms) asc,t.player limit 100) r;
 return result;
end $function$;
CREATE OR REPLACE FUNCTION radiology_trivia.short_invite(op text, kind text DEFAULT NULL::text, target uuid DEFAULT NULL::uuid, code text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); a radiology_trivia.invitation_aliases%rowtype; expiry timestamptz; host uuid;
begin
 if u is null then raise exception 'Authentication required';end if;
 if op='create' then
 if kind='group' then select q.host,q.expires_at into host,expiry from radiology_trivia.group_quizzes q where q.id=target;
 elsif kind='invite' then select q.host,q.expires_at into host,expiry from radiology_trivia.group_invites i join radiology_trivia.group_quizzes q on q.id=i.quiz_id where i.id=target;
 elsif kind='duel' then select m.host,m.expires_at into host,expiry from radiology_trivia.matches m where m.id=target;else raise exception 'Invalid invitation';end if;
 if host is distinct from u or expiry<=clock_timestamp() then raise exception 'Invitation unavailable';end if;
 insert into radiology_trivia.invitation_aliases(kind,target,owner,expires_at) values(kind,target,u,expiry)
 on conflict on constraint invitation_aliases_kind_target_key do update set expires_at=excluded.expires_at returning * into a;
 return jsonb_build_object('code',a.code,'expires_at',a.expires_at);
 elsif op='resolve' then
 select * into a from radiology_trivia.invitation_aliases x where x.code=lower(short_invite.code) and x.expires_at>clock_timestamp();
 if not found then raise exception 'Invitation unavailable';end if;
 if a.kind='invite' and not exists(select 1 from radiology_trivia.group_invites i where i.id=a.target and (i.accepted_by is null or i.accepted_by=u)) then raise exception 'Invitation unavailable';end if;
 return jsonb_build_object('target_code',case when a.kind='duel' then a.target::text else a.kind||'-'||a.target::text end);
 else raise exception 'Invalid action';end if;
end $function$;
CREATE OR REPLACE FUNCTION radiology_trivia.progress(op text, expected_revision bigint DEFAULT NULL::bigint, snapshot jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); b radiology_trivia.progress_backups%rowtype;
begin
 if u is null then raise exception 'Authentication required';end if;
 if op='get' then
 select * into b from radiology_trivia.progress_backups where player=u;
 if not found then return jsonb_build_object('revision',0,'snapshot',null);end if;
 elsif op='put' then
 if expected_revision is null or expected_revision<0 or jsonb_typeof(snapshot) is distinct from 'object' or snapshot->>'schema_version' is distinct from '1' or octet_length(snapshot::text)>1000000 then raise exception 'Invalid backup';end if;
 if expected_revision=0 then
 insert into radiology_trivia.progress_backups(player,snapshot) values(u,snapshot) on conflict do nothing returning * into b;
 else
 update radiology_trivia.progress_backups p set snapshot=progress.snapshot,revision=p.revision+1,updated_at=now() where p.player=u and p.revision=expected_revision returning * into b;
 end if;
 if not found then raise exception 'Backup changed on another device; reload first';end if;
 else raise exception 'Invalid operation';end if;
 return jsonb_build_object('revision',b.revision,'snapshot',b.snapshot,'updated_at',b.updated_at);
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
 return jsonb_build_object('id',m.id,'title',m.title,'total',jsonb_array_length(m.questions),'seconds',m.seconds,'capacity',m.capacity,'expires_at',m.expires_at,'host_name',coalesce((select display_name from radiology_trivia.student_profiles where player=m.host),'Quiz host'),'host_photo',(select avatar_png from radiology_trivia.student_profiles where player=m.host),'recipient_name',case when op='preview_invite' then i.label else null end,'joined',(select count(*) from radiology_trivia.group_players where quiz_id=m.id));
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
 select coalesce(jsonb_agg(to_jsonb(r) order by r.joined_at),'[]'::jsonb) into roster from (select substr(md5(m.id::text||p.player::text),1,8) as player_code,p.player=u as you,p.player=m.host as host,coalesce(sp.display_name,k.label,case when p.player=m.host then 'Host' else 'Student '||substr(md5(m.id::text||p.player::text),1,8) end) as name,sp.avatar_png as photo,p.joined_at,p.idx as answered,case when p.done then 'completed' when p.idx>0 or p.started_at is not null then 'in_progress' else 'accepted' end as status,case when p.done then p.score end as score,case when p.done then p.elapsed_ms end as elapsed_ms from radiology_trivia.group_players p left join radiology_trivia.group_invites k on k.quiz_id=p.quiz_id and k.accepted_by=p.player left join radiology_trivia.student_profiles sp on sp.player=p.player where p.quiz_id=m.id) r;
 if u=m.host then select coalesce(jsonb_agg(jsonb_build_object('id',k.id,'label',k.label,'status',case when k.accepted_by is null then 'pending' else 'accepted' end,'created_at',k.created_at) order by k.created_at),'[]'::jsonb) into invites from radiology_trivia.group_invites k where k.quiz_id=m.id;else invites:='[]'::jsonb;end if;
 return base||jsonb_build_object('host',u=m.host,'participants',roster,'invites',invites);
end $function$;
CREATE OR REPLACE FUNCTION radiology_trivia.student_profile(op text, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); p radiology_trivia.student_profiles%rowtype; n text; a text;
begin
 if u is null then raise exception 'Authentication required';end if;
 if op='put' then
 n:=trim(payload->>'display_name');a:=payload->>'avatar_png';
 if n is null or length(n) not between 1 and 60 or (a is not null and (length(a)>180000 or a !~ '^[A-Za-z0-9+/=]+$' or substring(decode(a,'base64') from 1 for 8)<>decode('89504e470d0a1a0a','hex'))) then raise exception 'Invalid profile';end if;
 insert into radiology_trivia.student_profiles(player,display_name,avatar_png) values(u,n,a) on conflict(player) do update set display_name=excluded.display_name,avatar_png=excluded.avatar_png,updated_at=now();
 elsif op<>'get' then raise exception 'Invalid action';end if;
 select * into p from radiology_trivia.student_profiles where player=u;
 return jsonb_build_object('display_name',coalesce(p.display_name,'Student'),'avatar_png',p.avatar_png);
end $function$;
CREATE OR REPLACE FUNCTION public.radiology_trivia_short_invite(op text, kind text DEFAULT NULL::text, target uuid DEFAULT NULL::uuid, code text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select radiology_trivia.short_invite(op,kind,target,code)$function$;
CREATE OR REPLACE FUNCTION public.radiology_trivia_leaderboard(window_days integer DEFAULT 7)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select radiology_trivia.leaderboard(window_days)$function$;
CREATE OR REPLACE FUNCTION public.radiology_trivia_profile(op text, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select radiology_trivia.student_profile(op,payload)$function$;
CREATE OR REPLACE FUNCTION public.radiology_trivia_progress(op text, expected_revision bigint DEFAULT NULL::bigint, snapshot jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select radiology_trivia.progress(op,expected_revision,snapshot)$function$;
revoke all on function radiology_trivia.short_invite(text,text,uuid,text) from public,anon,authenticated;grant execute on function radiology_trivia.short_invite(text,text,uuid,text) to authenticated;
revoke all on function radiology_trivia.progress(text,bigint,jsonb) from public,anon,authenticated;grant execute on function radiology_trivia.progress(text,bigint,jsonb) to authenticated;
revoke all on function radiology_trivia.student_profile(text,jsonb) from public,anon,authenticated;grant execute on function radiology_trivia.student_profile(text,jsonb) to authenticated;
revoke all on function radiology_trivia.leaderboard(integer) from public,anon,authenticated;grant execute on function radiology_trivia.leaderboard(integer) to authenticated;
revoke all on function public.radiology_trivia_short_invite(text,text,uuid,text) from public,anon,authenticated;grant execute on function public.radiology_trivia_short_invite(text,text,uuid,text) to authenticated;
revoke all on function public.radiology_trivia_progress(text,bigint,jsonb) from public,anon,authenticated;grant execute on function public.radiology_trivia_progress(text,bigint,jsonb) to authenticated;
revoke all on function public.radiology_trivia_profile(text,jsonb) from public,anon,authenticated;grant execute on function public.radiology_trivia_profile(text,jsonb) to authenticated;
revoke all on function public.radiology_trivia_leaderboard(integer) from public,anon,authenticated;grant execute on function public.radiology_trivia_leaderboard(integer) to authenticated;
