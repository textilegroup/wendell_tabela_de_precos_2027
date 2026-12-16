-- Tabela 2027: imposto 2026 ou 2027 escolhido em cada coluna de preço —
-- migração ADITIVA. Coluna "anos" (um ano por preço). As funções de cálculo
-- passam a usar o ano de cada coluna; sem escolha, valem como antes
-- (2026 nas linhas _2027, 2027 nas linhas _cbs). Pode rodar mais de uma vez.

alter table public.wgi_price_coefficients add column if not exists anos jsonb;

create or replace function public.wgi_precos_calc_2027(p_key text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare v_c public.wgi_price_coefficients; v_out jsonb;
        v_icms double precision; v_pis double precision; v_ct double precision;
        v_t26 double precision; v_t27 double precision;
begin
  select * into v_c from public.wgi_price_coefficients where version_key = p_key;
  if not found then raise exception 'versao_inexistente'; end if;
  -- Imposto de cada coluna pelo ano escolhido (anos[i]); sem escolha, 2026.
  v_icms := v_c.icms::double precision;
  v_pis  := coalesce(v_c.pis, 0.0925)::double precision;
  v_ct   := coalesce(v_c.cbs, 0.112)::double precision + coalesce(v_c.ibs, 0.001)::double precision;
  v_t26  := v_icms + v_pis * (1 - v_icms);
  v_t27  := v_icms * (1 + v_ct) / (1 + v_icms * v_ct);
  select jsonb_build_object(
    'version_key', p_key,
    'tiers',       jsonb_array_length(v_c.margins),
    'updated_at',  v_c.updated_at,
    'cbs',         v_c.cbs,
    'ibs',         v_c.ibs,
    'rows', coalesce(jsonb_agg(linha order by q.cat_ef, q.ordem_ef, codigo), '[]'::jsonb)
  )
  into v_out
  from (
    select p.code as codigo,
           public.wgi_custo_de(p.code, 'precos_atual') as custo,
           public.wgi_foto_de(p.code) as foto,
           coalesce(p.ordem_2027, p.ordem) as ordem_ef,
           coalesce(p.category_2027, p.category) as cat_ef,
           coalesce(p.color_2027, p.color) as cor_ef,
           p.*
      from public.wgi_products p
     where coalesce(p.visivel_2027, p.visivel, true)
  ) q,
  lateral (
    select jsonb_build_object(
             'cat', q.cat_ef, 'code', q.code, 'color', q.cor_ef, 'ipi', q.ipi,
             'foto', q.foto,
             'prices', (
               select jsonb_agg(
                        case when t.den <= 0.0001 or q.custo is null then null
                             else to_jsonb(q.custo::double precision / t.den) end
                        order by t.i)
                 from (
                   select g.i,
                          1::double precision - (
                            case when coalesce((v_c.anos ->> (g.i - 1))::int, 2026) = 2027
                                 then v_t27 else v_t26 end
                            + coalesce((v_c.commissions ->> (g.i - 1))::double precision, 0)
                            + coalesce((v_c.margins      ->> (g.i - 1))::double precision, 0)
                          ) as den
                     from generate_series(1, jsonb_array_length(v_c.margins)) as g(i)
                 ) t
             )
           ) as linha
  ) l;
  return v_out;
end;
$function$;

create or replace function public.wgi_precos_calc_cbs(p_key text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare v_c public.wgi_price_coefficients; v_out jsonb;
        v_icms double precision; v_pis double precision; v_ct double precision;
        v_t26 double precision; v_t27 double precision;
begin
  select * into v_c from public.wgi_price_coefficients where version_key = p_key;
  if not found then raise exception 'versao_inexistente'; end if;
  -- Imposto de cada coluna pelo ano escolhido (anos[i]); sem escolha, 2027.
  v_icms := v_c.icms::double precision;
  v_pis  := coalesce(v_c.pis, 0.0925)::double precision;
  v_ct   := coalesce(v_c.cbs, 0.112)::double precision + coalesce(v_c.ibs, 0.001)::double precision;
  v_t26  := v_icms + v_pis * (1 - v_icms);
  v_t27  := v_icms * (1 + v_ct) / (1 + v_icms * v_ct);
  select jsonb_build_object(
    'version_key', p_key,
    'tiers',       jsonb_array_length(v_c.margins),
    'updated_at',  v_c.updated_at,
    'cbs',         v_c.cbs,
    'ibs',         v_c.ibs,
    'rows', coalesce(jsonb_agg(linha order by q.cat_ef, q.ordem_ef, codigo), '[]'::jsonb)
  )
  into v_out
  from (
    select p.code as codigo,
           public.wgi_custo_de(p.code, 'precos_atual') as custo,
           public.wgi_foto_de(p.code) as foto,
           coalesce(p.ordem_2027, p.ordem) as ordem_ef,
           coalesce(p.category_2027, p.category) as cat_ef,
           coalesce(p.color_2027, p.color) as cor_ef,
           p.*
      from public.wgi_products p
     where coalesce(p.visivel_2027, p.visivel, true)
  ) q,
  lateral (
    select jsonb_build_object(
             'cat', q.cat_ef, 'code', q.code, 'color', q.cor_ef, 'ipi', q.ipi,
             'foto', q.foto,
             'prices', (
               select jsonb_agg(
                        case when t.den <= 0.0001 or q.custo is null then null
                             else to_jsonb(q.custo::double precision / t.den) end
                        order by t.i)
                 from (
                   select g.i,
                          1::double precision - (
                            case when coalesce((v_c.anos ->> (g.i - 1))::int, 2027) = 2027
                                 then v_t27 else v_t26 end
                            + coalesce((v_c.commissions ->> (g.i - 1))::double precision, 0)
                            + coalesce((v_c.margins      ->> (g.i - 1))::double precision, 0)
                          ) as den
                     from generate_series(1, jsonb_array_length(v_c.margins)) as g(i)
                 ) t
             )
           ) as linha
  ) l;
  return v_out;
end;
$function$;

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
               'tabelas', tabelas, 'nomes', nomes, 'padrao', padrao, 'anos', anos, 'updated_at', updated_at)), '{}'::jsonb)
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
             'tabelas', tabelas, 'nomes', nomes, 'padrao', padrao, 'anos', anos, 'updated_at', updated_at)), '{}'::jsonb)
      from public.wgi_price_coefficients
     where version_key like '%\_cbs'
  ));
end;
$function$;

