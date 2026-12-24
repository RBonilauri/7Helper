-- À lancer tel quel : tout est annulé à la fin. Une ligne « ok » par contrôle.
begin;

insert into helper7.groups (id, name, code_hash, members) values
  ('00000000-0000-4000-8000-00000000000a', 'A', encode(sha256('CODEA'), 'hex'), '{x,y}'),
  ('00000000-0000-4000-8000-00000000000b', 'B', encode(sha256('CODEB'), 'hex'), '{z}');

create temp table resultat (controle text, ok boolean);
grant all on resultat to anon;
set local role anon;

do $$
declare
  j jsonb;
  jeu jsonb := '[{"id":"00000000-0000-4000-8000-000000000001","deleted":false,"payload":{"n":1}}]';
begin
  insert into resultat select 'mauvais code refusé', public.helper7_sync('FAUX') = '{"error":"code"}';
  insert into resultat select 'code vide refusé', public.helper7_sync(null) = '{"error":"code"}';

  j := public.helper7_sync('CODEA', jeu);
  insert into resultat select 'partie envoyée puis lue', j -> 'games' -> 0 -> 'payload' = '{"n":1}' and j -> 'members' = '["x","y"]';

  j := public.helper7_sync('CODEB');
  insert into resultat select 'autre groupe ne la voit pas', j -> 'games' = '[]';

  perform public.helper7_sync('CODEB', '[{"id":"00000000-0000-4000-8000-000000000001","deleted":true}]');
  j := public.helper7_sync('CODEA');
  insert into resultat select 'autre groupe ne peut pas la supprimer', jsonb_array_length(j -> 'games') = 1;

  j := public.helper7_sync('CODEA', '[{"id":"00000000-0000-4000-8000-000000000001","deleted":true}]', now());
  insert into resultat select 'suppression transmise', (j -> 'games' -> 0 ->> 'deleted')::boolean and j -> 'games' -> 0 -> 'payload' = 'null';

  begin
    perform 1 from helper7.games;
    insert into resultat values ('tables fermées', false);
  exception when insufficient_privilege then
    insert into resultat values ('tables fermées', true);
  end;
end $$;

reset role;
select * from resultat;
rollback;
