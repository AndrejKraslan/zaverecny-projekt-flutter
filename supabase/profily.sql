create table if not exists public.profily (
  id uuid primary key references auth.users (id) on delete cascade,
  vytvoreny timestamptz not null default now(),
  suhlas_poloha timestamptz
);

alter table public.profily enable row level security;

drop policy if exists "profily_citanie_vlastneho" on public.profily;
create policy "profily_citanie_vlastneho" on public.profily
  for select to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "profily_uprava_vlastneho" on public.profily;
create policy "profily_uprava_vlastneho" on public.profily
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

grant select, update on public.profily to authenticated;

create or replace function public.vytvor_profil()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profily (id, suhlas_poloha)
  values (
    new.id,
    case
      when new.raw_user_meta_data ->> 'suhlas_poloha' = 'true' then now()
    end
  );
  return new;
end;
$$;

drop trigger if exists po_registracii on auth.users;
create trigger po_registracii
  after insert on auth.users
  for each row execute function public.vytvor_profil();
