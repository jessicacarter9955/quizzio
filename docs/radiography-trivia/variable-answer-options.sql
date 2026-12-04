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

CREATE OR REPLACE FUNCTION radiology_trivia.play(op text, mid uuid DEFAULT NULL::uuid, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); m radiology_trivia.matches%rowtype; t radiology_trivia.turns%rowtype; q jsonb; n int; ms bigint; valid boolean; a int; nowts timestamptz:=clock_timestamp();
begin
 if u is null then raise exception 'Authentication required';end if;
 if op='create' then
 if jsonb_typeof(payload->'questions') is distinct from 'array' then raise exception 'Invalid questions';end if;
 n:=jsonb_array_length(payload->'questions');
 if n not between 1 and 100 or octet_length(payload::text)>250000 then raise exception 'Invalid pack size';end if;
 for q in select value from jsonb_array_elements(payload->'questions') loop
 if jsonb_typeof(q->'question') is distinct from 'string' or length(q->>'question') not between 1 and 2000 or not coalesce(q->>'correct_option' in ('A','B','C','D'),false) or exists(select 1 from unnest(array['option_a','option_b']) as k where jsonb_typeof(q->k) is distinct from 'string' or length(trim(q->>k)) not between 1 and 1000)
 or exists(select 1 from unnest(array['option_c','option_d']) as k where q ? k and q->k <> 'null'::jsonb and (jsonb_typeof(q->k) is distinct from 'string' or length(trim(q->>k)) not between 1 and 1000))
 or (q->>'option_d' is not null and q->>'option_c' is null)
 or nullif(trim(q->>('option_'||lower(q->>'correct_option'))),'') is null
 or (select count(*) from unnest(array['option_a','option_b','option_c','option_d']) as k where q->>k is not null) <> (select count(distinct lower(trim(q->>k))) from unnest(array['option_a','option_b','option_c','option_d']) as k where q->>k is not null) then raise exception 'Invalid question';end if;end loop;
 if (select count(*) from radiology_trivia.matches where host=u and created_at>now()-interval '1 hour')>=20 then raise exception 'Too many matches';end if;
 insert into radiology_trivia.matches(host,questions,seconds) values(u,payload->'questions',(payload->>'seconds')::int) returning * into m;
 insert into radiology_trivia.turns(match_id,player) values(m.id,u);
 return jsonb_build_object('id',m.id,'seconds',m.seconds);
 end if;
 select * into m from radiology_trivia.matches where id=mid for update;
 if not found or m.expires_at<nowts then raise exception 'Match unavailable';end if;
 if op='join' and u<>m.host and m.guest is null then update radiology_trivia.matches set guest=u where id=mid returning * into m;insert into radiology_trivia.turns(match_id,player) values(mid,u);end if;
 if u<>m.host and u is distinct from m.guest then raise exception 'Match unavailable';end if;
 select * into t from radiology_trivia.turns where match_id=mid and player=u for update;
 n:=jsonb_array_length(m.questions);
 if op='answer' then
 if t.done or t.started_at is null or (payload->>'index')::int is distinct from t.idx then raise exception 'Invalid turn';end if;
 ms:=greatest(0,floor(extract(epoch from (nowts-t.started_at))*1000)::bigint);
 a:=(payload->>'choice')::int;
 if a is null or a not between -1 and 3 or (a>=0 and nullif(trim(m.questions->t.idx->>('option_'||substring('abcd' from a+1 for 1))),'') is null) then raise exception 'Invalid answer';end if;
 valid:=ms<=m.seconds*1000 and a between 0 and 3 and (m.questions->t.idx->>'correct_option')=substring('ABCD' from a+1 for 1);
 update radiology_trivia.turns set idx=idx+1,started_at=null,score=score+case when valid then 1 else 0 end,elapsed_ms=elapsed_ms+least(ms,m.seconds*1000),done=(idx+1=n) where match_id=mid and player=u returning * into t;
 elsif op='question' and not t.done then
 if t.started_at is null then update radiology_trivia.turns set started_at=nowts where match_id=mid and player=u returning * into t;end if;
 q:=m.questions->t.idx;
 return jsonb_build_object('index',t.idx,'total',n,'seconds',m.seconds,'remaining_ms',greatest(0,m.seconds*1000-floor(extract(epoch from (nowts-t.started_at))*1000)::bigint),'question',jsonb_build_object('question',q->'question','option_a',q->'option_a','option_b',q->'option_b','option_c',q->'option_c','option_d',q->'option_d'));
 elsif op not in ('status','join','question','answer') then raise exception 'Invalid action';end if;
 return jsonb_build_object('id',m.id,'total',n,'seconds',m.seconds,'done',t.done,'index',t.idx,'waiting',m.guest is null or (select count(*) from radiology_trivia.turns where match_id=mid and done)<2,'results',case when (select count(*) from radiology_trivia.turns where match_id=mid and done)=2 then (select jsonb_agg(jsonb_build_object('you',player=u,'score',score,'elapsed_ms',elapsed_ms) order by score desc,elapsed_ms asc) from radiology_trivia.turns where match_id=mid) else null end);
end $function$;
