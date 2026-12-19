CREATE OR REPLACE FUNCTION public.berry_convert_balance(p_user uuid, p_slot uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE v_balance numeric; v_slot public.booking_slots%ROWTYPE; v_booking public.bookings%ROWTYPE; v_rental numeric; v_credit numeric;
BEGIN
 PERFORM public.berry_assert_customer_booking(p_user,false);
 SELECT balance INTO v_balance FROM public.users WHERE id=p_user FOR UPDATE;
 IF NOT FOUND OR v_balance IS NULL OR v_balance::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Invalid account balance'; END IF;
 SELECT s.* INTO v_slot FROM public.booking_slots s JOIN public.bookings b ON b.id=s.booking_id WHERE s.id=p_slot AND b.user_id=p_user FOR UPDATE OF s,b;
 IF NOT FOUND THEN RAISE EXCEPTION 'Booking not found'; END IF;
 SELECT * INTO v_booking FROM public.bookings WHERE id=v_slot.booking_id;
 IF v_slot.status IS DISTINCT FROM 'booked' OR v_booking.payment_status IS DISTINCT FROM 'paid' THEN RAISE EXCEPTION 'Booking is not eligible for conversion'; END IF;
 IF v_slot.slot_date IS NULL OR v_slot.start_time IS NULL OR ((v_slot.slot_date+v_slot.start_time) AT TIME ZONE 'Asia/Manila') < clock_timestamp()+interval '12 hours' THEN RAISE EXCEPTION 'Too close to start time to convert'; END IF;
 IF v_booking.total_amount IS NULL OR v_booking.total_amount<=0 OR v_booking.total_amount::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Invalid booking amount'; END IF;
 SELECT sum(price) INTO v_rental FROM public.booking_slots WHERE booking_id=v_booking.id;
 IF v_slot.price IS NULL OR v_slot.price<=0 OR v_slot.price::text IN ('NaN','Infinity','-Infinity') OR round(v_slot.price,2)<>v_slot.price OR v_rental IS NULL OR v_rental::text IN ('NaN','Infinity','-Infinity') OR v_rental>v_booking.total_amount OR EXISTS (SELECT 1 FROM public.booking_slots WHERE booking_id=v_booking.id AND (price IS NULL OR price<=0 OR price::text IN ('NaN','Infinity','-Infinity') OR round(price,2)<>price)) THEN RAISE EXCEPTION 'Invalid historical rental amount'; END IF;
 v_credit:=v_slot.price;
 UPDATE public.booking_slots SET status='converted' WHERE id=p_slot;
 UPDATE public.users SET balance=v_balance+v_credit WHERE id=p_user;
 INSERT INTO public.balance_transactions(user_id,amount,type,description) VALUES(p_user,v_credit,'conversion','Converted booking on '||v_slot.slot_date::text||' '||to_char(v_slot.start_time,'HH24:MI'));
 RETURN jsonb_build_object('success',true,'creditAmount',v_credit,'newBalance',v_balance+v_credit);
END; $function$
;
