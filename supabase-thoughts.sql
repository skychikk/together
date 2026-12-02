-- «Думаю о тебе»: когда каждый из пары последний раз нажал кнопку. Запустить после supabase.sql.
create table if not exists public.thoughts (
  pair text not null,
  from_role text not null check (from_role in ('boy', 'girl')),
  sent_at timestamptz not null default now(),
  primary key (pair, from_role)
);
alter table public.thoughts enable row level security;

create or replace function public.send_thought(p_pair text, p_role text)
returns bigint
language sql security definer set search_path = public as $$
  insert into thoughts (pair, from_role, sent_at) values (p_pair, p_role, now())
  on conflict (pair, from_role) do update set sent_at = now()
  returning (extract(epoch from sent_at) * 1000)::bigint;
$$;

create or replace function public.get_thoughts(p_pair text)
returns table(from_role text, ms bigint)
language sql security definer set search_path = public as $$
  select t.from_role, (extract(epoch from t.sent_at) * 1000)::bigint from thoughts t where t.pair = p_pair;
$$;

grant execute on function public.send_thought(text, text), public.get_thoughts(text) to anon;
