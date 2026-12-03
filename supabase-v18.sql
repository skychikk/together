-- v18: больше записей в списке (500 вместо 120) и загрузка фото календаря по дням.
-- Запустить один раз в Supabase → SQL Editor после остальных supabase*.sql.
begin;

create or replace function public.pair_space_list(p_pair uuid, p_device uuid, p_category text)
returns table (id uuid, kind text, name text, title text, body text, detail text,
  created_ms bigint, visible_ms bigint, attachment boolean, mine boolean, checked boolean)
language sql stable security definer set search_path = '' as $$
  select i.id, i.kind, i.name, i.title, i.body, i.detail,
    (extract(epoch from i.created_at) * 1000)::bigint,
    (extract(epoch from i.visible_at) * 1000)::bigint,
    i.payload is not null, i.device = p_device, i.checked
  from public.pair_space_items i
  where i.pair = p_pair and p_device is not null
    and (p_category is null or split_part(i.kind, '_', 1) = p_category)
    and (i.visible_at <= now() or i.device = p_device)
  order by i.created_at desc, i.id desc limit 500;
$$;

-- Записи одного вида с detail (дата yyyy-MM-dd) в промежутке — фото дней календаря за месяц или за день.
create or replace function public.pair_space_days(p_pair uuid, p_device uuid, p_kind text, p_from text, p_to text)
returns table (id uuid, kind text, name text, title text, body text, detail text,
  created_ms bigint, visible_ms bigint, attachment boolean, mine boolean, checked boolean)
language sql stable security definer set search_path = '' as $$
  select i.id, i.kind, i.name, i.title, i.body, i.detail,
    (extract(epoch from i.created_at) * 1000)::bigint,
    (extract(epoch from i.visible_at) * 1000)::bigint,
    i.payload is not null, i.device = p_device, i.checked
  from public.pair_space_items i
  where i.pair = p_pair and p_device is not null and i.kind = p_kind
    and i.detail between p_from and p_to
    and (i.visible_at <= now() or i.device = p_device)
  order by i.created_at, i.id limit 2000;
$$;

create index if not exists pair_space_items_days on public.pair_space_items (pair, kind, detail);

revoke all on function public.pair_space_days(uuid, uuid, text, text, text) from public, anon, authenticated;
grant execute on function public.pair_space_list(uuid, uuid, text),
  public.pair_space_days(uuid, uuid, text, text, text) to anon, authenticated;

notify pgrst, 'reload schema';
commit;
