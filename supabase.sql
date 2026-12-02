-- Общий календарь пары. Вставить целиком в Supabase → SQL Editor → Run.
-- Таблицы закрыты (RLS без политик): читать и писать можно только через функции ниже,
-- и только зная секретный код пары.

create table if not exists public.couples (
  pair text primary key,
  start_date date
);

create table if not exists public.memories (
  pair text not null,
  day date not null,
  caption text not null default '',
  thumb text,          -- маленькое фото, base64 jpeg
  photo text,          -- большое фото, base64 jpeg
  updated_at timestamptz not null default now(),
  primary key (pair, day)
);

alter table public.couples enable row level security;
alter table public.memories enable row level security;

-- Версия записи = миллисекунды времени изменения (число сравнивать надёжнее, чем текст даты).
create or replace function public.list_memories(p_pair text)
returns table(day text, caption text, has_photo boolean, ver bigint)
language sql security definer set search_path = public as $$
  select to_char(m.day, 'YYYY-MM-DD'), m.caption, m.thumb is not null,
         (extract(epoch from m.updated_at) * 1000)::bigint
  from memories m where m.pair = p_pair;
$$;

create or replace function public.get_photo(p_pair text, p_day text, p_kind text)
returns text
language sql security definer set search_path = public as $$
  select case when p_kind = 'thumb' then thumb else photo end
  from memories where pair = p_pair and day = p_day::date;
$$;

-- Пустое фото (null) не стирает уже сохранённое: так подпись можно править, не перезаливая фото.
create or replace function public.save_memory(p_pair text, p_day text, p_caption text, p_thumb text, p_photo text)
returns bigint
language sql security definer set search_path = public as $$
  insert into memories as m (pair, day, caption, thumb, photo, updated_at)
  values (p_pair, p_day::date, p_caption, p_thumb, p_photo, now())
  on conflict (pair, day) do update
    set caption = excluded.caption,
        thumb = coalesce(excluded.thumb, m.thumb),
        photo = coalesce(excluded.photo, m.photo),
        updated_at = now()
  returning (extract(epoch from updated_at) * 1000)::bigint;
$$;

create or replace function public.delete_memory(p_pair text, p_day text)
returns integer
language sql security definer set search_path = public as $$
  with d as (delete from memories where pair = p_pair and day = p_day::date returning 1)
  select count(*)::integer from d;
$$;

create or replace function public.get_start(p_pair text)
returns text
language sql security definer set search_path = public as $$
  select to_char(start_date, 'YYYY-MM-DD') from couples where pair = p_pair;
$$;

create or replace function public.set_start(p_pair text, p_date text)
returns text
language sql security definer set search_path = public as $$
  insert into couples (pair, start_date) values (p_pair, p_date::date)
  on conflict (pair) do update set start_date = excluded.start_date
  returning to_char(start_date, 'YYYY-MM-DD');
$$;

grant execute on function
  public.list_memories(text), public.get_photo(text, text, text),
  public.save_memory(text, text, text, text, text), public.delete_memory(text, text),
  public.get_start(text), public.set_start(text, text)
to anon;

-- Дальше запустить supabase-notes.sql (заметки) и supabase-thoughts.sql («думаю о тебе»), supabase-moods.sql (настроение), supabase-v2.sql (виды касаний, записка, вопрос дня, важные даты).
