begin;
alter table public.booking_requests add column if not exists quote_accepted_at timestamptz;
alter table public.booking_requests add column if not exists works_order jsonb;
create or replace function public.capture_works_order() returns trigger language plpgsql security definer set search_path=public as $$
declare brand jsonb;
begin
 if TG_OP='INSERT' then
  if new.works_order is not null or new.quote_accepted_at is not null then raise exception 'Invalid works order'; end if;
  return new;
 end if;
 new.works_order := old.works_order;
 new.quote_accepted_at := old.quote_accepted_at;
 if old.quote_state='sent' and new.quote_state='accepted' and auth.uid()=old.customer_id then
  new.quote_accepted_at := now();
 elsif new.quote_version is distinct from old.quote_version then
  new.quote_accepted_at := null;
 end if;
 if old.works_order is not null and (new.final_quote is distinct from old.final_quote or new.quote_version is distinct from old.quote_version or new.jobs is distinct from old.jobs or new.confirmed_date is distinct from old.confirmed_date or new.confirmed_time is distinct from old.confirmed_time) then
  raise exception 'Agreed works order is locked; changes require a new agreement';
 end if;
 if new.status='confirmed' and old.status is distinct from 'confirmed' and old.works_order is null and new.quote_state='accepted' and new.final_quote is not null then
  select jsonb_build_object('name',company_name,'email',contact_email,'registration',company_registration_number,'logo',logo_path,'accent',theme_accent) into brand from public.businesses where id=new.business_id;
  new.works_order := jsonb_build_object('reference','WO-'||upper(new.id::text),'issued_at',now(),'business',brand,'customer',jsonb_build_object('name',new.customer_name,'email',new.customer_email,'phone',new.phone,'postcode',new.postcode),'quote',new.final_quote,'accepted_at',new.quote_accepted_at,'quote_version',new.quote_version,'date',new.confirmed_date,'time',new.confirmed_time);
 end if;
 return new;
end $$;
drop trigger if exists capture_works_order on public.booking_requests;
create trigger capture_works_order before insert or update on public.booking_requests for each row execute function public.capture_works_order();
commit;
