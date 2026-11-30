begin;
alter table public.services add column if not exists requires_quote boolean not null default false;
alter table public.booking_requests add column if not exists requires_quote boolean not null default false;
create or replace function public.guard_booking_quote() returns trigger language plpgsql set search_path=public as $$
begin
 if TG_OP='INSERT' then
  if new.final_quote is not null or new.quote_state is not null or new.quote_version is not null then raise exception 'Quote cannot be supplied on a new request'; end if;
  new.requires_quote := coalesce(new.requires_quote,false) or exists (
   select 1 from jsonb_array_elements(new.jobs) j
   where j->>'requires_quote'='true' or exists (
    select 1 from public.services s where s.business_id=new.business_id and s.requires_quote
    and (s.id::text=j->>'service_id' or s.name=j->>'name')
   )
  );
 else
  new.requires_quote := old.requires_quote;
  if new.status in ('confirmed','completed') and
    ((new.requires_quote and new.quote_state is distinct from 'accepted') or new.quote_state in ('sent','declined')) then
   raise exception 'Customer must accept the final quote first';
  end if;
 end if;
 return new;
end $$;
drop trigger if exists guard_booking_quote on public.booking_requests;
create trigger guard_booking_quote before insert or update on public.booking_requests for each row execute function public.guard_booking_quote();
commit;
