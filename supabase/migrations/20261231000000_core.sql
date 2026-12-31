-- Study & Life Organizer: cloud copy of the on-device tables (phases 1-3).
-- The app writes locally first and syncs here. Rows are private to their owner.

create sequence public.sync_rev;
revoke all on sequence public.sync_rev from public, anon, authenticated;

-- Newest edit wins, and every accepted write gets the next revision number,
-- which devices use as their download cursor. The per-user lock makes revisions
-- become visible in order, so a device can't skip a row still being written.
create function public.sync_stamp() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.updated_at <= old.updated_at then return null; end if;
    new.user_id := old.user_id;
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(new.user_id::text, 0));
  new.rev := pg_catalog.nextval('public.sync_rev');
  return new;
end $$;
revoke execute on function public.sync_stamp() from public, anon, authenticated;

create table public.subjects (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  name text not null check (length(name) between 1 and 200),
  color bigint not null,
  icon text not null default 'book'
);
create index subjects_user_rev on public.subjects (user_id, rev);
alter table public.subjects enable row level security;
create policy "own rows" on public.subjects for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.subjects from anon;
grant select, insert, update, delete on public.subjects to authenticated;
create trigger subjects_stamp before insert or update on public.subjects
  for each row execute function public.sync_stamp();

create table public.lessons (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  subject_id text not null,
  title text not null check (length(title) between 1 and 300),
  chapter text not null default '',
  page_from int,
  page_to int,
  description text not null default '',
  done boolean not null default false
);
create index lessons_user_rev on public.lessons (user_id, rev);
alter table public.lessons enable row level security;
create policy "own rows" on public.lessons for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.lessons from anon;
grant select, insert, update, delete on public.lessons to authenticated;
create trigger lessons_stamp before insert or update on public.lessons
  for each row execute function public.sync_stamp();

create table public.tasks (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null check (length(title) between 1 and 300),
  description text not null default '',
  category text not null,
  subject_id text,
  lesson_id text,
  parent_id text,
  duration_min int not null check (duration_min between 0 and 1440),
  break_after_min int not null default 0 check (break_after_min between 0 and 1440),
  start_at timestamptz,
  deadline timestamptz,
  priority int not null default 1,
  done boolean not null default false,
  completed_at timestamptz,
  locked boolean not null default false,
  sort_order bigint not null default 0
);
create index tasks_user_rev on public.tasks (user_id, rev);
alter table public.tasks enable row level security;
create policy "own rows" on public.tasks for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.tasks from anon;
grant select, insert, update, delete on public.tasks to authenticated;
create trigger tasks_stamp before insert or update on public.tasks
  for each row execute function public.sync_stamp();

create table public.commitments (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  weekdays int not null default 0,
  date timestamptz,
  start_min int not null,
  end_min int not null,
  check (end_min > start_min)
);
create index commitments_user_rev on public.commitments (user_id, rev);
alter table public.commitments enable row level security;
create policy "own rows" on public.commitments for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.commitments from anon;
grant select, insert, update, delete on public.commitments to authenticated;
create trigger commitments_stamp before insert or update on public.commitments
  for each row execute function public.sync_stamp();

create table public.timer_sessions (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  task_id text,
  subject_id text,
  is_break boolean not null,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  planned_sec int not null,
  actual_sec int not null,
  completed boolean not null
);
create index timer_sessions_user_rev on public.timer_sessions (user_id, rev);
alter table public.timer_sessions enable row level security;
create policy "own rows" on public.timer_sessions for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.timer_sessions from anon;
grant select, insert, update, delete on public.timer_sessions to authenticated;
create trigger timer_sessions_stamp before insert or update on public.timer_sessions
  for each row execute function public.sync_stamp();

create table public.reminders (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  task_id text,
  at timestamptz not null,
  recurrence text not null default 'once',
  enabled boolean not null default true
);
create index reminders_user_rev on public.reminders (user_id, rev);
alter table public.reminders enable row level security;
create policy "own rows" on public.reminders for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.reminders from anon;
grant select, insert, update, delete on public.reminders to authenticated;
create trigger reminders_stamp before insert or update on public.reminders
  for each row execute function public.sync_stamp();

-- Lets a signed-in user erase their account and, by cascade, all their rows.
create function public.delete_my_account() returns void
language sql security definer set search_path = '' as $$
  delete from auth.users where id = (select auth.uid());
$$;
revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
