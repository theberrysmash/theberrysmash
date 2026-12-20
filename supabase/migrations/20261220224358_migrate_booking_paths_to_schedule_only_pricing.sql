CREATE OR REPLACE FUNCTION public.berry_daily_rate(p_periods jsonb,p_hour integer) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path TO '' AS $$ SELECT public.berry_daily_rate(p_periods,NULL::numeric,p_hour) $$;
CREATE OR REPLACE FUNCTION public.berry_date_rate(p_periods jsonb,p_rules jsonb,p_date date,p_hour integer) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path TO '' AS $$ SELECT public.berry_date_rate(p_periods,NULL::numeric,p_rules,p_date,p_hour) $$;
DO $$
DECLARE r record; d text; n text;
BEGIN
 FOR r IN SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.prokind='f' AND p.proname IN ('berry_admin_walkin_multi_quoted','berry_pay_balance','berry_pay_balance_quoted','berry_set_court_booking_enabled','berry_start_manual_payment','berry_start_manual_payment_quoted','berry_validate_booking')
 LOOP
  d:=pg_get_functiondef(r.oid);
  n:=replace(d,'public.berry_date_rate(c.daily_rate_periods,c.hourly_rate,c.advanced_rate_rules,','public.berry_date_rate(c.daily_rate_periods,c.advanced_rate_rules,');
  IF n=d THEN RAISE EXCEPTION 'Expected legacy pricing dependency not found in function %',r.oid::regprocedure; END IF;
  EXECUTE n;
 END LOOP;
END $$;
