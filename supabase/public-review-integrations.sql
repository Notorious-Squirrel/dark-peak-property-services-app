begin;
alter table public.businesses add column if not exists google_review_url text not null default '', add column if not exists facebook_review_url text not null default '', add column if not exists public_reviews_enabled boolean not null default false;
create table if not exists public.public_review_clicks (
 booking_id uuid references public.booking_requests(id) on delete cascade,
 platform text not null check(platform in ('google','facebook')),
 created_at timestamptz not null default now(),
 primary key(booking_id,platform)
);
alter table public.public_review_clicks enable row level security;
revoke all on public.public_review_clicks from anon,authenticated;
grant select on public.public_review_clicks to authenticated;
drop policy if exists "Members read review clicks" on public.public_review_clicks;
create policy "Members read review clicks" on public.public_review_clicks for select to authenticated using(exists(select 1 from public.booking_requests b join public.business_members m on m.business_id=b.business_id where b.id=booking_id and m.user_id=auth.uid()));
create or replace function public.record_public_review_click(p_booking uuid,p_platform text)
returns void language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is null or not exists(select 1 from public.booking_requests b join public.businesses d on d.id=b.business_id where b.id=p_booking and b.customer_id=auth.uid() and b.status='completed' and d.public_reviews_enabled and ((p_platform='google' and d.google_review_url<>'') or (p_platform='facebook' and d.facebook_review_url<>''))) then raise exception 'Review invitation unavailable'; end if;
 insert into public.public_review_clicks(booking_id,platform) values(p_booking,p_platform) on conflict do nothing;
end $$;
revoke all on function public.record_public_review_click(uuid,text) from public,anon;
grant execute on function public.record_public_review_click(uuid,text) to authenticated;
commit;