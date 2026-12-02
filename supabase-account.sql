begin;

create table if not exists public.together_account_state (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  profile jsonb not null check (jsonb_typeof(profile) = 'object'
    and char_length(coalesce(profile->>'name', '')) between 1 and 160
    and char_length(coalesce(profile->>'avatar', '')) between 1 and 400000),
  updated_at timestamptz not null default now()
);

create table if not exists public.together_account_files (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  path text not null check (path = 'memories.json' or path ~ '^(photos|thumbs)/[0-9]{4}-[0-9]{2}-[0-9]{2}\.jpg$'),
  digest text not null check (digest ~ '^[0-9a-f]{64}$'),
  contents text not null check (octet_length(contents) between 1 and 3333336),
  updated_at timestamptz not null default now(),
  primary key (user_id, path)
);

alter table public.together_account_state enable row level security;
alter table public.together_account_files enable row level security;
revoke all on public.together_account_state, public.together_account_files from public, anon, authenticated;
grant select, insert, update on public.together_account_state to authenticated;
grant select, insert, update, delete on public.together_account_files to authenticated;

create policy "own account profile" on public.together_account_state
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "own account files" on public.together_account_files
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

notify pgrst, 'reload schema';
commit;
