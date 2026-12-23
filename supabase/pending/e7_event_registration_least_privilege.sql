-- Release-gate hardening: berry_event_registrations is mutated through guarded RPCs.
-- Keep authenticated owner/admin reads under existing RLS; remove unnecessary direct mutation/admin privileges.
-- Reviewed with rollback-only live pretest on 2026-12-23. DO NOT apply without release activation approval.

revoke all privileges on table public.berry_event_registrations from anon;
revoke insert, update, delete, truncate, references, trigger on table public.berry_event_registrations from authenticated;
grant select on table public.berry_event_registrations to authenticated;
