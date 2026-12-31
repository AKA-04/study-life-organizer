-- Library, studio, revision, life lists and tutor chats, plus private file
-- storage. Same row format and access rules as the first migration.

alter table public.lessons add column done_at timestamptz;
alter table public.tasks add column document_id text;

create table public.folders (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  name text not null,
  parent_id text,
  subject_id text,
  kind text not null default 'folder'
);

create table public.documents (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  kind text not null,
  file_name text not null,
  size int not null default 0,
  subject_id text,
  lesson_id text,
  chapter text not null default '',
  folder_id text,
  page_count int not null default 0,
  text_state text not null default 'pending',
  added_at timestamptz not null,
  uploaded boolean not null default false
);

create table public.document_pages (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  document_id text not null,
  page int not null,
  heading text not null default '',
  content text not null,
  ocr boolean not null default false
);

create table public.collection_items (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  folder_id text not null,
  document_id text not null
);

create table public.notes (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  kind text not null default 'note',
  title text not null,
  body text not null default '',
  subject_id text,
  lesson_id text,
  document_id text,
  page int,
  created_at timestamptz not null
);

create table public.studio_items (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  kind text not null,
  title text not null,
  content text not null,
  subject_id text,
  lesson_id text,
  document_id text,
  personal_note text not null default '',
  by_ai boolean not null default false,
  created_at timestamptz not null
);

create table public.flashcards (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  front text not null,
  back text not null,
  subject_id text,
  lesson_id text,
  document_id text,
  page int,
  due_at timestamptz not null,
  interval_days int not null default 0,
  ease int not null default 250,
  lapses int not null default 0
);

create table public.card_reviews (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  card_id text not null,
  at timestamptz not null,
  grade int not null
);

create table public.quizzes (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  subject_id text,
  lesson_id text,
  document_id text,
  exam_id text,
  time_limit_min int not null default 0,
  mock boolean not null default false,
  by_ai boolean not null default false,
  created_at timestamptz not null
);

create table public.quiz_questions (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  quiz_id text not null,
  kind text not null,
  prompt text not null,
  options text not null default '[]',
  answer text not null,
  explanation text not null default '',
  lesson_id text,
  page int,
  sort_order int not null default 0
);

create table public.quiz_attempts (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  quiz_id text not null,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  correct int not null,
  total int not null,
  answers text not null
);

create table public.exams (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  subject_id text,
  at timestamptz not null,
  place text not null default '',
  notes text not null default '',
  lesson_ids text not null default '[]'
);

create table public.revisions (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  subject_id text,
  lesson_id text,
  exam_id text,
  cycle int not null default 1,
  page_from int,
  page_to int,
  due_at timestamptz not null,
  done_at timestamptz,
  confidence int
);

create table public.habits (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  kind text not null default 'habit',
  weekdays int not null default 127,
  remind_min int,
  sort_order int not null default 0
);

create table public.habit_logs (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  habit_id text not null,
  day timestamptz not null
);

create table public.user_lists (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  kind text not null,
  deadline timestamptz,
  notes text not null default '',
  created_at timestamptz not null
);

create table public.list_items (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  list_id text not null,
  title text not null,
  quantity text not null default '',
  done boolean not null default false,
  sort_order int not null default 0
);

create table public.conversations (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  title text not null,
  style text not null default 'simple',
  subject_id text,
  lesson_id text,
  document_ids text not null default '[]',
  use_notes boolean not null default false,
  last_at timestamptz not null
);

create table public.messages (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  updated_at bigint not null,
  deleted boolean not null default false,
  rev bigint not null default 0,
  conversation_id text not null,
  role text not null,
  content text not null,
  sources text not null default '[]',
  image_document_id text,
  at timestamptz not null
);

do $$
declare t text;
begin
  foreach t in array array[
    'folders',
    'documents',
    'document_pages',
    'collection_items',
    'notes',
    'studio_items',
    'flashcards',
    'card_reviews',
    'quizzes',
    'quiz_questions',
    'quiz_attempts',
    'exams',
    'revisions',
    'habits',
    'habit_logs',
    'user_lists',
    'list_items',
    'conversations',
    'messages'
  ] loop
    execute format('create index %I on public.%I (user_id, rev)', t || '_user_rev', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "own rows" on public.%I for all to authenticated
      using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('create trigger %I before insert or update on public.%I
      for each row execute function public.sync_stamp()', t || '_stamp', t);
  end loop;
end $$;

-- What each account used today. Written only by the server function; users can
-- read their own rows.
create table public.ai_usage (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  at timestamptz not null default now(),
  job text not null,
  input_tokens int not null default 0,
  output_tokens int not null default 0,
  ok boolean
);
create index ai_usage_user_at on public.ai_usage (user_id, at);
alter table public.ai_usage enable row level security;
create policy "own usage" on public.ai_usage for select to authenticated
  using (user_id = (select auth.uid()));
revoke all on public.ai_usage from anon, authenticated;
grant select on public.ai_usage to authenticated;

-- Counts and records a request in one step, so parallel requests can't pass
-- the limits. Returns the new row's id, 0 when there were too many requests this
-- minute, or null when today's are used up.
create function public.ai_begin(p_user uuid, p_job text, p_per_minute int, p_per_day int)
returns bigint language plpgsql security definer set search_path = '' as $$
declare new_id bigint;
begin
  perform pg_advisory_xact_lock(hashtextextended(p_user::text, 0));
  if (select count(*) from public.ai_usage
      where user_id = p_user and at > now() - interval '1 day') >= p_per_day then
    return null;
  end if;
  if (select count(*) from public.ai_usage
      where user_id = p_user and at > now() - interval '1 minute') >= p_per_minute then
    return 0;
  end if;
  insert into public.ai_usage (user_id, job) values (p_user, p_job) returning id into new_id;
  return new_id;
end $$;
revoke execute on function public.ai_begin(uuid, text, int, int) from public, anon, authenticated;
grant execute on function public.ai_begin(uuid, text, int, int) to service_role;
grant select, insert, update on public.ai_usage to service_role;

-- Private files: <user id>/<document id>/<file name>.
insert into storage.buckets (id, name, public, file_size_limit)
values ('documents', 'documents', false, 52428800);
create policy "own files read" on storage.objects for select to authenticated
  using (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "own files add" on storage.objects for insert to authenticated
  with check (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "own files change" on storage.objects for update to authenticated
  using (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "own files remove" on storage.objects for delete to authenticated
  using (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text);
