-- Заметки парня и девушки. Запустить один раз поверх supabase.sql.
alter table public.memories
  add column if not exists note_boy text not null default '',
  add column if not exists note_girl text not null default '';

drop function if exists public.list_memories(text);
create function public.list_memories(p_pair text)
returns table(day text, caption text, has_photo boolean, ver bigint, note_boy text, note_girl text)
language sql security definer set search_path = public as $$
  select to_char(m.day, 'YYYY-MM-DD'), m.caption, m.thumb is not null,
         (extract(epoch from m.updated_at) * 1000)::bigint, m.note_boy, m.note_girl
  from memories m where m.pair = p_pair;
$$;

-- null в заметке = не трогать её: так каждый меняет только свою.
create or replace function public.save_memory(p_pair text, p_day text, p_caption text, p_thumb text, p_photo text,
                                              p_note_boy text, p_note_girl text)
returns bigint
language sql security definer set search_path = public as $$
  insert into memories as m (pair, day, caption, thumb, photo, note_boy, note_girl, updated_at)
  values (p_pair, p_day::date, p_caption, p_thumb, p_photo, coalesce(p_note_boy, ''), coalesce(p_note_girl, ''), now())
  on conflict (pair, day) do update
    set caption = excluded.caption,
        thumb = coalesce(excluded.thumb, m.thumb),
        photo = coalesce(excluded.photo, m.photo),
        note_boy = coalesce(p_note_boy, m.note_boy),
        note_girl = coalesce(p_note_girl, m.note_girl),
        updated_at = now()
  returning (extract(epoch from updated_at) * 1000)::bigint;
$$;

grant execute on function public.list_memories(text),
  public.save_memory(text, text, text, text, text, text, text) to anon;
