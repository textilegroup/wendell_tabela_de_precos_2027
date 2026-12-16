-- Representante recebe o ano (imposto 2026/2027) de cada coluna, para
-- mostrar "+ CBS/IBS" ou "+ IPI" ao lado do preço. Só acrescenta 'anos'.

create or replace function public.wgi_precos_repr_2027(p_icms text default '18')
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare v_c public.wgi_price_coefficients; v_key text;
begin
  if not public.app_tem_acesso('precos') then
    raise exception 'sem_acesso' using errcode = '28000';
  end if;
  if p_icms not in ('18','4') then
    raise exception 'icms_invalido';
  end if;
  v_key := 'repr' || p_icms || '_2027';
  select * into v_c from public.wgi_price_coefficients where version_key = v_key;
  return public.wgi_precos_calc_2027(v_key)
      || jsonb_build_object('commissions', v_c.commissions,
                            'nomes', v_c.nomes, 'anos', v_c.anos,
                            'tabelas', coalesce(v_c.tabelas,
                               (select jsonb_agg(g.i) from generate_series(1, jsonb_array_length(v_c.margins)) g(i))));
end;
$function$;

create or replace function public.wgi_precos_repr_cbs(p_icms text default '18')
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare v_c public.wgi_price_coefficients; v_key text;
begin
  if not public.app_tem_acesso('precos') then
    raise exception 'sem_acesso' using errcode = '28000';
  end if;
  if p_icms not in ('18','4') then
    raise exception 'icms_invalido';
  end if;
  v_key := 'repr' || p_icms || '_cbs';
  select * into v_c from public.wgi_price_coefficients where version_key = v_key;
  return public.wgi_precos_calc_cbs(v_key)
      || jsonb_build_object('commissions', v_c.commissions,
                            'nomes', v_c.nomes, 'anos', v_c.anos,
                            'tabelas', coalesce(v_c.tabelas,
                               (select jsonb_agg(g.i) from generate_series(1, jsonb_array_length(v_c.margins)) g(i))));
end;
$function$;
