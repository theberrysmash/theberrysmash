-- E7: allow the approved Exclusive Event type while preserving historical event values.
alter table public.berry_events
  drop constraint if exists berry_events_event_type_check;

alter table public.berry_events
  add constraint berry_events_event_type_check
  check (event_type = any (array[
    'open_play'::text,
    'tournament'::text,
    'exclusive_event'::text,
    'coaching_clinic'::text,
    'community'::text,
    'promotional'::text,
    'other'::text
  ]));
