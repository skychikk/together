-- Настроение: последнее выбранное каждым из пары. Запустить после supabase.sql.
create table if not exists public.moods (
  pair text not null,
  from_role text not null check (from_role in ('boy', 'girl')),
  mood text not null check (length(mood) <= 20),
  set_at timestamptz not null default now(),
  primary key (pair, from_role)
);
alter table public.moods enable row level security;

create or replace function public.set_mood(p_pair text, p_role text, p_mood text)
returns bigint
language sql security definer set search_path = public as $$
  insert into moods (pair, from_role, mood, set_at) values (p_pair, p_role, p_mood, now())
  on conflict (pair, from_role) do update set mood = excluded.mood, set_at = now()
  returning (extract(epoch from set_at) * 1000)::bigint;
$$;

create or replace function public.get_moods(p_pair text)
returns table(from_role text, mood text, ms bigint)
language sql security definer set search_path = public as $$
  select m.from_role, m.mood, (extract(epoch from m.set_at) * 1000)::bigint from moods m where m.pair = p_pair;
$$;

grant execute on function public.set_mood(text, text, text), public.get_moods(text) to anon;
