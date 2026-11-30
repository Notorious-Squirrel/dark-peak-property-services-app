begin;
create table if not exists public.booking_feedback (
 booking_id uuid primary key references public.booking_requests(id) on delete cascade,
 score integer not null check(score between 0 and 10),
 comment text not null default '' check(char_length(comment)<=1000),
 created_at timestamptz not null default now()
);
alter table public.booking_feedback enable row level security;
revoke all on public.booking_feedback from anon,authenticated;
grant select on public.booking_feedback to authenticated;
drop policy if exists "Booking feedback readers" on public.booking_feedback;
create policy "Booking feedback readers" on public.booking_feedback for select to authenticated using (
 exists(select 1 from public.booking_requests b where b.id=booking_id and (b.customer_id=auth.uid() or exists(select 1 from public.business_members m where m.business_id=b.business_id and m.user_id=auth.uid())))
);
create or replace function public.submit_booking_feedback(p_booking uuid,p_score integer,p_comment text)
returns void language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is null or not exists(select 1 from public.booking_requests where id=p_booking and customer_id=auth.uid() and status='completed') then raise exception 'Only your completed bookings can be reviewed'; end if;
 insert into public.booking_feedback(booking_id,score,comment) values(p_booking,p_score,coalesce(p_comment,''));
end $$;
revoke all on function public.submit_booking_feedback(uuid,integer,text) from public,anon;
grant execute on function public.submit_booking_feedback(uuid,integer,text) to authenticated;
commit;