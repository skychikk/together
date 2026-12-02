begin;

create table if not exists public.pair_space_items (
  id uuid primary key,
  pair uuid not null,
  device uuid not null,
  kind text not null,
  name text not null,
  title text not null,
  body text not null,
  detail text not null,
  payload text,
  created_at timestamptz not null default now(),
  visible_at timestamptz not null default now(),
  checked boolean not null default false
);
create index if not exists pair_space_items_feed
  on public.pair_space_items (pair, created_at desc, id);
alter table public.pair_space_items enable row level security;
revoke all on public.pair_space_items from public, anon, authenticated;

create or replace function public.pair_space_send(
  p_pair uuid, p_device uuid, p_id uuid, p_kind text, p_name text,
  p_title text, p_body text, p_detail text, p_payload text, p_visible_ms bigint
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare saved uuid;
begin
  if p_pair is null or p_device is null or p_id is null or p_visible_ms is null
    or p_kind is null or p_kind !~ '^(signal|feel|plan|memory|date|gift|play|room|near|theme)_[a-z]{2,18}$'
    or p_name is null or char_length(p_name) > 160
    or p_title is null or char_length(p_title) > 300
    or p_body is null or char_length(p_body) > 3000
    or p_detail is null or char_length(p_detail) > 600
    or coalesce(octet_length(p_payload), 0) > 3333336
    or p_visible_ms < 0 or p_visible_ms > 4102444800000 then
    raise exception 'Invalid pair-space item' using errcode = '22023';
  end if;
  -- Serialize writes within one pair so concurrent requests also respect the storage cap.
  perform pg_advisory_xact_lock(hashtextextended(p_pair::text, 0));
  if (
    select count(*) >= 2500 or
      coalesce(sum(octet_length(i.payload)::bigint), 0) + coalesce(octet_length(p_payload), 0) > 100000000
    from public.pair_space_items as i where i.pair = p_pair and i.id <> p_id
  ) then raise exception 'Pair space is full' using errcode = '22023'; end if;
  insert into public.pair_space_items as i
    (id, pair, device, kind, name, title, body, detail, payload, visible_at)
  values
    (p_id, p_pair, p_device, p_kind, p_name, p_title, p_body, p_detail, p_payload,
     greatest(now(), to_timestamp(p_visible_ms::double precision / 1000.0)))
  on conflict (id) do update set
    name = excluded.name, title = excluded.title, body = excluded.body, detail = excluded.detail,
    payload = excluded.payload, visible_at = excluded.visible_at, created_at = now()
  where i.device = p_device and i.pair = p_pair and i.kind = p_kind
  returning i.id into saved;
  if saved is null then raise exception 'Item not available' using errcode = '22023'; end if;
  return saved;
end
$$;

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
  order by i.created_at desc, i.id desc limit 120;
$$;

create or replace function public.pair_space_file(p_pair uuid, p_device uuid, p_id uuid)
returns text language sql stable security definer set search_path = '' as $$
  select i.payload from public.pair_space_items i
  where i.id = p_id and i.pair = p_pair and p_device is not null
    and (i.visible_at <= now() or i.device = p_device);
$$;

create or replace function public.pair_space_update(
  p_pair uuid, p_device uuid, p_id uuid, p_checked boolean
) returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if p_checked is null then
    delete from public.pair_space_items i where i.id = p_id and i.pair = p_pair and i.device = p_device;
  else
    update public.pair_space_items i set checked = p_checked
    where i.id = p_id and i.pair = p_pair and p_device is not null and i.visible_at <= now()
      and i.kind in ('plan_task', 'plan_shopping', 'plan_wish', 'plan_goal', 'plan_habit', 'play_challenge');
  end if;
  return found;
end
$$;

revoke all on function public.pair_space_send(uuid, uuid, uuid, text, text, text, text, text, text, bigint),
  public.pair_space_list(uuid, uuid, text), public.pair_space_file(uuid, uuid, uuid),
  public.pair_space_update(uuid, uuid, uuid, boolean) from public, anon, authenticated;
grant execute on function public.pair_space_send(uuid, uuid, uuid, text, text, text, text, text, text, bigint),
  public.pair_space_list(uuid, uuid, text), public.pair_space_file(uuid, uuid, uuid),
  public.pair_space_update(uuid, uuid, uuid, boolean) to anon, authenticated;

notify pgrst, 'reload schema';
commit;
