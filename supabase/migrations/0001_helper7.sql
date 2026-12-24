-- 7Helper partage le projet Supabase « majungle » mais vit dans son propre
-- schéma, qui n'est pas exposé par l'API. Une seule fonction publique y donne
-- accès, et seulement avec le code du groupe.

create schema helper7;
revoke all on schema helper7 from public, anon, authenticated;

create table helper7.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  code_hash text not null unique,
  members text[] not null default '{}',
  created_at timestamptz not null default now()
);

create table helper7.games (
  id uuid primary key,
  group_id uuid not null references helper7.groups (id) on delete cascade,
  payload jsonb,
  deleted boolean not null default false,
  updated_at timestamptz not null default clock_timestamp(),
  constraint payload_present check (deleted or payload is not null),
  constraint payload_size check (payload is null or pg_column_size(payload) < 20000)
);
create index games_group_updated on helper7.games (group_id, updated_at);

alter table helper7.groups enable row level security;
alter table helper7.games enable row level security;

create function public.helper7_sync(p_code text, p_games jsonb default '[]', p_since timestamptz default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  g helper7.groups;
  v_cursor timestamptz := clock_timestamp();
begin
  -- Code tiré au hasard sur près de 60 bits : le deviner n'est pas réaliste.
  select * into g from helper7.groups
  where code_hash = encode(sha256(convert_to(coalesce(p_code, ''), 'UTF8')), 'hex');
  if not found then
    return jsonb_build_object('error', 'code');
  end if;

  if jsonb_typeof(p_games) <> 'array' or jsonb_array_length(p_games) > 100 then
    raise exception 'envoi invalide';
  end if;

  -- La dernière écriture reçue l'emporte. Une partie d'un autre groupe n'est
  -- jamais modifiée.
  insert into helper7.games as t (id, group_id, payload, deleted, updated_at)
  select distinct on (r.id) r.id, g.id, case when r.deleted then null else r.payload end, r.deleted, clock_timestamp()
  from jsonb_to_recordset(p_games) as r (id uuid, payload jsonb, deleted boolean)
  on conflict (id) do update
    set payload = excluded.payload, deleted = excluded.deleted, updated_at = excluded.updated_at
    where t.group_id = g.id;

  return jsonb_build_object(
    'cursor', v_cursor,
    'members', to_jsonb(g.members),
    'games', coalesce((
      select jsonb_agg(jsonb_build_object('id', t.id, 'deleted', t.deleted, 'payload', t.payload))
      from helper7.games t
      -- Une minute de recouvrement, pour ne pas manquer un envoi simultané.
      where t.group_id = g.id and (p_since is null and not t.deleted or t.updated_at > p_since - interval '1 minute')
    ), '[]'::jsonb)
  );
end;
$$;

revoke all on function public.helper7_sync(text, jsonb, timestamptz) from public;
grant execute on function public.helper7_sync(text, jsonb, timestamptz) to anon, authenticated;
