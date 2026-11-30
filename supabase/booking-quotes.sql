begin;
alter table public.booking_requests add column if not exists final_quote jsonb;
alter table public.booking_requests add column if not exists quote_state text;
alter table public.booking_requests add column if not exists quote_version uuid;
create or replace function public.guard_booking_quote() returns trigger language plpgsql set search_path=public as $$
begin
 if TG_OP='INSERT' then
  if new.final_quote is not null or new.quote_state is not null or new.quote_version is not null then raise exception 'Quote cannot be supplied on a new request'; end if;
 elsif new.status in ('confirmed','completed') and new.quote_state in ('sent','declined') then
  raise exception 'Customer must accept the quote first';
 end if;
 return new;
end $$;
drop trigger if exists guard_booking_quote on public.booking_requests;
create trigger guard_booking_quote before insert or update on public.booking_requests for each row execute function public.guard_booking_quote();
create or replace function public.respond_booking_quote(p_booking uuid,p_version uuid,p_accept boolean) returns void language plpgsql security definer set search_path=public as $$
begin
 update public.booking_requests set quote_state=case when p_accept then 'accepted' else 'declined' end,updated_at=now()
 where id=p_booking and customer_id=auth.uid() and quote_version=p_version and quote_state='sent' and status='requested';
 if not found then raise exception 'Quote no longer available; refresh your bookings'; end if;
end $$;
revoke all on function public.respond_booking_quote(uuid,uuid,boolean) from public,anon;
grant execute on function public.respond_booking_quote(uuid,uuid,boolean) to authenticated;
commit;
