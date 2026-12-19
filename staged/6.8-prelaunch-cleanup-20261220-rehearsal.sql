BEGIN;
SET LOCAL lock_timeout='3s';
LOCK TABLE public.bookings,public.booking_slots,public.berry_manual_payments,public.balance_transactions,public.berry_reservation_holds,public.berry_booking_email_events,public.berry_manual_confirmation_queue,public.pending_payments,public.berry_reservation_requests,public.berry_booking_paddle_rentals,public.berry_event_refund_requests,public.users,public.courts IN SHARE ROW EXCLUSIVE MODE;
DO $guard$ BEGIN
IF NOT EXISTS (SELECT 1 FROM public.bookings x HAVING count(*)=3 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='4d595b1d054299de125fa81a4db774b7') THEN RAISE EXCEPTION 'Changed bookings'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.booking_slots x HAVING count(*)=8 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='893008d8ef00a3dd370f51cad976ebc7') THEN RAISE EXCEPTION 'Changed booking_slots'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.berry_manual_payments x HAVING count(*)=2 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='11a700d35b8a09d33fc42db3678c2d0e') THEN RAISE EXCEPTION 'Changed berry_manual_payments'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.balance_transactions x HAVING count(*)=9 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='8a36bf56113814e3c05c0fc9a32a63f2') THEN RAISE EXCEPTION 'Changed balance_transactions'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.berry_reservation_holds x HAVING count(*)=4 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='e5e19b135f529a0049842a02c6239f2c') THEN RAISE EXCEPTION 'Changed berry_reservation_holds'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.berry_booking_email_events x HAVING count(*)=6 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='d5531a462a04d5fd994416149c730d08') THEN RAISE EXCEPTION 'Changed berry_booking_email_events'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.berry_manual_confirmation_queue x HAVING count(*)=1 AND md5(coalesce(string_agg(to_jsonb(x)::text,',' order by to_jsonb(x)::text),''))='35a3f8b44b4b8af81d72d278a32d978f') THEN RAISE EXCEPTION 'Changed berry_manual_confirmation_queue'; END IF;
IF EXISTS(SELECT 1 FROM public.pending_payments) OR EXISTS(SELECT 1 FROM public.berry_reservation_requests) OR EXISTS(SELECT 1 FROM public.berry_booking_paddle_rentals) OR EXISTS(SELECT 1 FROM public.berry_event_refund_requests) OR (SELECT count(*) FROM public.courts)<>5 OR (SELECT count(*) FROM public.courts WHERE booking_enabled)<>1 OR NOT EXISTS(SELECT 1 FROM public.courts WHERE name='Court 1' AND booking_enabled AND status='maintenance_booking') OR (SELECT sum(balance) FROM public.users)<>1250 OR EXISTS(SELECT 1 FROM public.users u WHERE coalesce(u.balance,0)<>coalesce((SELECT sum(amount) FROM public.balance_transactions t WHERE t.user_id=u.id),0)) THEN RAISE EXCEPTION 'Safety gate failed'; END IF;
END $guard$;
CREATE TEMP TABLE cleanup_profiles ON COMMIT DROP AS SELECT id,to_jsonb(u)-'balance' attributes FROM public.users u;
CREATE TEMP TABLE cleanup_auth ON COMMIT DROP AS SELECT id FROM auth.users;
DELETE FROM public.berry_manual_confirmation_queue;
DELETE FROM public.berry_booking_email_events;
DELETE FROM public.berry_reservation_holds;
DELETE FROM public.berry_manual_payments;
DELETE FROM public.booking_slots;
DELETE FROM public.bookings;
DELETE FROM public.balance_transactions;
UPDATE public.users SET balance=0 WHERE balance<>0;
DO $verify$ BEGIN
IF EXISTS(SELECT 1 FROM public.bookings) OR EXISTS(SELECT 1 FROM public.booking_slots) OR EXISTS(SELECT 1 FROM public.berry_manual_payments) OR EXISTS(SELECT 1 FROM public.balance_transactions) OR EXISTS(SELECT 1 FROM public.berry_reservation_holds) OR EXISTS(SELECT 1 FROM public.berry_booking_email_events) OR EXISTS(SELECT 1 FROM public.berry_manual_confirmation_queue) OR EXISTS(SELECT 1 FROM public.users WHERE balance<>0) OR EXISTS(SELECT 1 FROM cleanup_profiles b FULL JOIN public.users u USING(id) WHERE b.id IS NULL OR u.id IS NULL OR b.attributes IS DISTINCT FROM to_jsonb(u)-'balance') OR EXISTS(SELECT 1 FROM cleanup_auth b FULL JOIN auth.users u USING(id) WHERE b.id IS NULL OR u.id IS NULL) THEN RAISE EXCEPTION 'Cleanup invariant failed'; END IF;
END $verify$;
ROLLBACK;