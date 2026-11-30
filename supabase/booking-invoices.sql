begin;
alter table public.booking_requests add column if not exists invoice jsonb;
alter table public.businesses add column if not exists invoice_payment_instructions text not null default '';
alter table public.businesses add column if not exists invoice_address text not null default '';
alter table public.businesses add column if not exists invoice_due_days integer not null default 14;
create sequence if not exists public.one_list_invoice_number;
create or replace function public.capture_booking_invoice() returns trigger language plpgsql security definer set search_path=public as $$
declare brand jsonb; q jsonb; n bigint; total numeric; paid numeric;
begin
 if TG_OP='INSERT' then
  if new.invoice is not null then raise exception 'Invalid invoice'; end if;
  return new;
 end if;
 new.invoice := old.invoice;
 if new.status='completed' and old.status is distinct from 'completed' then
  if old.status is distinct from 'confirmed' then raise exception 'Confirm appointment before completion'; end if;
  if old.invoice is not null then raise exception 'Invoice already issued'; end if;
  q := old.works_order->'quote';
  if q is not null then
   total := (q->>'total')::numeric;
   paid := coalesce(new.actual_income,0);
   if paid<0 or paid>total then raise exception 'Payment must be between zero and agreed total'; end if;
   select jsonb_build_object('name',company_name,'email',contact_email,'registration',company_registration_number,'logo',logo_path,'accent',theme_accent,'address',invoice_address,'payment',invoice_payment_instructions,'due_days',greatest(0,least(invoice_due_days,365))) into brand from public.businesses where id=new.business_id;
   n := nextval('public.one_list_invoice_number');
   new.invoice := jsonb_build_object('reference','INV-'||lpad(n::text,8,'0'),'issued_at',now(),'due_date',current_date+coalesce((brand->>'due_days')::integer,14),'business',brand,'customer',old.works_order->'customer','quote',q,'works_reference',old.works_order->>'reference','completed_at',now());
  end if;
 end if;
 if old.invoice is not null and (new.status is distinct from 'completed' or new.actual_income is distinct from old.actual_income and (new.actual_income is null or new.actual_income<0 or new.actual_income>(old.invoice->'quote'->>'total')::numeric)) then raise exception 'Invalid invoice payment update'; end if;
 return new;
end $$;
drop trigger if exists capture_booking_invoice on public.booking_requests;
create trigger capture_booking_invoice before insert or update on public.booking_requests for each row execute function public.capture_booking_invoice();
commit;
