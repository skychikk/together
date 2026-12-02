-- Разные «думаю о тебе», записка дня, вопрос дня, важные даты. Запустить после supabase-thoughts.sql.

-- 1. Разные «думаю о тебе»: сердечко, обнимаю, целую, скучаю.
alter table public.thoughts add column if not exists kind text not null default 'heart'
  check (kind in ('heart', 'hug', 'kiss', 'miss'));

create or replace function public.send_thought(p_pair text, p_role text, p_kind text)
returns bigint
language sql security definer set search_path = public as $$
  insert into thoughts (pair, from_role, kind, sent_at) values (p_pair, p_role, p_kind, now())
  on conflict (pair, from_role) do update set kind = excluded.kind, sent_at = now()
  returning (extract(epoch from sent_at) * 1000)::bigint;
$$;

-- Старая версия приложения шлёт без вида — это сердечко.
create or replace function public.send_thought(p_pair text, p_role text)
returns bigint
language sql security definer set search_path = public as $$
  select public.send_thought(p_pair, p_role, 'heart');
$$;

drop function if exists public.get_thoughts(text);
create function public.get_thoughts(p_pair text)
returns table(from_role text, ms bigint, kind text)
language sql security definer set search_path = public as $$
  select t.from_role, (extract(epoch from t.sent_at) * 1000)::bigint, t.kind from thoughts t where t.pair = p_pair;
$$;

-- 2. Записка дня: последняя записка каждого.
create table if not exists public.day_notes (
  pair text not null,
  from_role text not null check (from_role in ('boy', 'girl')),
  body text not null check (length(body) <= 50),
  sent_at timestamptz not null default now(),
  primary key (pair, from_role)
);
alter table public.day_notes enable row level security;

create or replace function public.set_day_note(p_pair text, p_role text, p_body text)
returns bigint
language sql security definer set search_path = public as $$
  insert into day_notes (pair, from_role, body, sent_at) values (p_pair, p_role, p_body, now())
  on conflict (pair, from_role) do update set body = excluded.body, sent_at = now()
  returning (extract(epoch from sent_at) * 1000)::bigint;
$$;

create or replace function public.get_day_notes(p_pair text)
returns table(from_role text, body text, ms bigint)
language sql security definer set search_path = public as $$
  select n.from_role, n.body, (extract(epoch from n.sent_at) * 1000)::bigint from day_notes n where n.pair = p_pair;
$$;

-- 3. Вопрос дня: ответ второго виден только тому, кто уже ответил сам.
create table if not exists public.answers (
  pair text not null,
  day date not null,
  from_role text not null check (from_role in ('boy', 'girl')),
  body text not null check (length(body) <= 500),
  primary key (pair, day, from_role)
);
alter table public.answers enable row level security;

create or replace function public.save_answer(p_pair text, p_day text, p_role text, p_body text)
returns integer
language sql security definer set search_path = public as $$
  insert into answers (pair, day, from_role, body) values (p_pair, p_day::date, p_role, p_body)
  on conflict (pair, day, from_role) do update set body = excluded.body
  returning 1;
$$;

-- body = null значит «ответил, но тебе пока не видно».
create or replace function public.get_answers(p_pair text, p_day text, p_role text)
returns table(from_role text, body text)
language sql security definer set search_path = public as $$
  select a.from_role,
         case when a.from_role = p_role or exists (
           select 1 from answers b where b.pair = p_pair and b.day = p_day::date and b.from_role = p_role
         ) then a.body end
  from answers a where a.pair = p_pair and a.day = p_day::date;
$$;

-- 4. Важные даты.
create table if not exists public.important_dates (
  pair text not null,
  id text not null,
  title text not null check (length(title) <= 60),
  day date not null,
  primary key (pair, id)
);
alter table public.important_dates enable row level security;

create or replace function public.save_date(p_pair text, p_id text, p_title text, p_day text)
returns integer
language sql security definer set search_path = public as $$
  insert into important_dates (pair, id, title, day) values (p_pair, p_id, p_title, p_day::date)
  on conflict (pair, id) do update set title = excluded.title, day = excluded.day
  returning 1;
$$;

create or replace function public.delete_date(p_pair text, p_id text)
returns integer
language sql security definer set search_path = public as $$
  with d as (delete from important_dates where pair = p_pair and id = p_id returning 1)
  select count(*)::integer from d;
$$;

create or replace function public.list_dates(p_pair text)
returns table(id text, title text, day text)
language sql security definer set search_path = public as $$
  select i.id, i.title, to_char(i.day, 'YYYY-MM-DD') from important_dates i where i.pair = p_pair order by i.day;
$$;

grant execute on function
  public.send_thought(text, text, text), public.send_thought(text, text), public.get_thoughts(text),
  public.set_day_note(text, text, text), public.get_day_notes(text),
  public.save_answer(text, text, text, text), public.get_answers(text, text, text),
  public.save_date(text, text, text, text), public.delete_date(text, text), public.list_dates(text)
to anon;
