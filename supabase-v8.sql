-- v8: вибрация как вид касания, касания больше не копятся в pair_space_items. Запустить после supabase-pair-space.sql.

alter table public.thoughts drop constraint if exists thoughts_kind_check;
alter table public.thoughts add constraint thoughts_kind_check
  check (kind in ('heart', 'hug', 'kiss', 'miss', 'buzz'));

-- Касания теперь идут через thoughts (одна строка на человека), старые записи касаний не нужны.
delete from public.pair_space_items where kind in ('signal_heart', 'signal_kiss', 'signal_hug', 'signal_buzz');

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
  perform pg_advisory_xact_lock(hashtextextended(p_pair::text, 0));
  -- Старые версии приложения ещё шлют касания сюда: не даём им копиться до лимита.
  delete from public.pair_space_items i
  where i.pair = p_pair and i.kind in ('signal_heart', 'signal_kiss', 'signal_hug', 'signal_buzz')
    and i.created_at < now() - interval '1 day';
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

notify pgrst, 'reload schema';
