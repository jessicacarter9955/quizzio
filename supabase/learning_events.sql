create table if not exists public.wordweaver_learning_events (
 user_id uuid not null references auth.users(id) on delete cascade,
 event_id text not null check (length(event_id)=64),
 occurred_at timestamptz not null,
 word jsonb not null check (jsonb_typeof(word)='object' and octet_length(word::text)<=10000),
 attempt jsonb not null check (jsonb_typeof(attempt)='object' and octet_length(attempt::text)<=3000),
 primary key(user_id,event_id)
);
create index if not exists wordweaver_learning_events_user_time on public.wordweaver_learning_events(user_id,occurred_at,event_id);
alter table public.wordweaver_learning_events enable row level security;
revoke all on public.wordweaver_learning_events from anon, authenticated;
grant select,insert on public.wordweaver_learning_events to authenticated;
create policy wordweaver_events_own_read on public.wordweaver_learning_events for select to authenticated using ((select auth.uid())=user_id);
create policy wordweaver_events_own_insert on public.wordweaver_learning_events for insert to authenticated with check ((select auth.uid())=user_id);
