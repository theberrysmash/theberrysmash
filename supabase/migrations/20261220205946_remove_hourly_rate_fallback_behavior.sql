create or replace function public.berry_daily_rate(p_periods jsonb, p_fallback numeric, p_hour integer)
returns numeric
language plpgsql
immutable
set search_path=''
as $$
declare r jsonb; result numeric; matches integer:=0; lo integer; hi integer; rate numeric;
begin
 if p_hour is null or p_hour not between 0 and 22 then raise exception 'Invalid hour'; end if;
 if p_periods is null or jsonb_typeof(p_periods) is distinct from 'array' or jsonb_array_length(p_periods)=0 then
  raise exception 'Pricing schedule required';
 end if;
 for r in select value from jsonb_array_elements(p_periods) loop
  if jsonb_typeof(r->'start') is distinct from 'number' or jsonb_typeof(r->'end') is distinct from 'number' or jsonb_typeof(r->'rate') is distinct from 'number' then raise exception 'Invalid pricing period'; end if;
  if (r->>'start')::numeric<>trunc((r->>'start')::numeric) or (r->>'end')::numeric<>trunc((r->>'end')::numeric) then raise exception 'Invalid fractional hour'; end if;
  lo:=(r->>'start')::integer; hi:=(r->>'end')::integer; rate:=(r->>'rate')::numeric;
  if lo<0 or hi>23 or lo>=hi or rate::text in ('NaN','Infinity','-Infinity') or rate<=0 or rate>1666666666.66 or rate<>round(rate,2) then raise exception 'Invalid pricing period'; end if;
  if p_hour>=lo and p_hour<hi then matches:=matches+1; result:=rate; end if;
 end loop;
 if matches<>1 then raise exception 'Missing or overlapping pricing period'; end if;
 return result;
end $$;
