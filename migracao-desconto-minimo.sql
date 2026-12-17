-- Tabela 2027: desconto do Preço mínimo por ICMS (campo no painel de
-- coeficientes, padrão 15%). Migração ADITIVA; pode rodar mais de uma vez.
-- Só a Gerência lê.

alter table public.wgi_price_coefficients add column if not exists desc_min numeric;

create or replace function public.wgi_precos_ger_2027()
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare v_out jsonb;
begin
  if coalesce(public.app_permissao('precos'), '') <> 'admin' then
    raise exception 'sem_acesso' using errcode = '28000';
  end if;
  select jsonb_build_object(
    'products', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'cat', coalesce(p.category_2027, p.category), 'code', p.code,
               'color', coalesce(p.color_2027, p.color),
               'cost', public.wgi_custo_de(p.code, 'precos_atual'),
               'ipi', p.ipi, 'visivel', coalesce(p.visivel_2027, p.visivel),
               'foto', public.wgi_foto_de(p.code),
               'fonte', case fn.j ->> 'fonte' when 'LANDED3' then 'COGS3' else fn.j ->> 'fonte' end,
               'usd',   fn.j -> 'usd'
             ) order by coalesce(p.category_2027, p.category), coalesce(p.ordem_2027, p.ordem), p.code), '[]'::jsonb)
        from public.wgi_products p
        cross join lateral (select public.wgi_custo_fonte_de(p.code, 'precos_atual') as j) fn
    ),
    'params', (
      select coalesce(jsonb_object_agg(left(version_key, -5), jsonb_build_object(
               'icms', icms, 'pis', pis, 'cbs', cbs, 'ibs', ibs, 'margins', margins,
               'commissions', commissions, 'adjust', adjust,
               'tabelas', tabelas, 'nomes', nomes, 'padrao', padrao, 'anos', anos,
               'desc_min', desc_min, 'updated_at', updated_at)), '{}'::jsonb)
        from public.wgi_price_coefficients
       where version_key like '%\_2027'
    )
  ) into v_out;
  return v_out;
end;
$function$;

create or replace function public.wgi_precos_ger_cbs()
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare v_out jsonb;
begin
  if coalesce(public.app_permissao('precos'), '') <> 'admin' then
    raise exception 'sem_acesso' using errcode = '28000';
  end if;
  v_out := public.wgi_precos_ger_2027();
  return jsonb_set(v_out, '{params}', (
    select coalesce(jsonb_object_agg(left(version_key, -4), jsonb_build_object(
             'icms', icms, 'pis', pis, 'cbs', cbs, 'ibs', ibs,
             'margins', margins, 'commissions', commissions, 'adjust', adjust,
             'tabelas', tabelas, 'nomes', nomes, 'padrao', padrao, 'anos', anos,
             'desc_min', desc_min, 'updated_at', updated_at)), '{}'::jsonb)
      from public.wgi_price_coefficients
     where version_key like '%\_cbs'
  ));
end;
$function$;
