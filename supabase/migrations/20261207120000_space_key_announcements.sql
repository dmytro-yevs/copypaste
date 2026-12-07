-- Signed space key announcements. Each row is one device's statement that it
-- holds a key epoch, signed with its device-group key over the account, the
-- epoch, the device that created it, the devices it was sealed to and a time.
-- Any session of the account can write an envelope row naming a later epoch;
-- a device whose group signs waits only for an epoch a member signed here.
-- The server sees device ids, epoch numbers and the statements, which carry
-- no key material. Rows are immutable: a signer inserts its own and later
-- removes its older epochs. Older versions never read this table.
create table public.space_key_announcements (
    user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
    epoch bigint not null check (epoch between 0 and 9007199254740991),
    signer text not null check (signer ~ '^[A-Za-z0-9_-]{1,128}$'),
    statement text not null check (length(statement) between 1 and 4096),
    primary key (user_id, epoch, signer)
);
alter table public.space_key_announcements enable row level security;
alter table public.space_key_announcements force row level security;
revoke all on public.space_key_announcements from public, anon, authenticated;
grant select, delete on public.space_key_announcements to authenticated;
grant insert(epoch, signer, statement)
    on public.space_key_announcements to authenticated;
create policy space_key_announcements_select on public.space_key_announcements
    for select to authenticated using (user_id = (select auth.uid()));
create policy space_key_announcements_insert on public.space_key_announcements
    for insert to authenticated with check (user_id = (select auth.uid()));
create policy space_key_announcements_delete on public.space_key_announcements
    for delete to authenticated using (user_id = (select auth.uid()));

-- A group of 17 devices needs a few dozen rows. Serialized so concurrent
-- devices cannot pass the bound together.
create function public.bound_space_key_announcements() returns trigger
language plpgsql set search_path = pg_catalog, public as $$
begin
    perform pg_advisory_xact_lock(hashtextextended('announcements:' || new.user_id::text, 0));
    if (select count(*) from public.space_key_announcements where user_id = new.user_id) >= 1024 then
        raise exception 'Space key announcement quota exceeded';
    end if;
    return new;
end;
$$;
revoke all on function public.bound_space_key_announcements() from public, anon, authenticated;
create trigger bound_space_key_announcements before insert on public.space_key_announcements
    for each row execute function public.bound_space_key_announcements();

-- Deleting cloud data also removes the announcements.
create or replace function public.delete_my_cloud_data()
    returns void
    language plpgsql security definer
    set search_path = ''
    as $$
declare
    account uuid := auth.uid();
begin
    if account is null then
        raise exception 'Sign in to delete cloud data' using errcode = '42501';
    end if;
    delete from public.clipboard_items where user_id = account;
    delete from public.device_group_states where user_id = account;
    delete from public.space_key_envelopes where user_id = account;
    delete from public.space_key_announcements where user_id = account;
end;
$$;
revoke all on function public.delete_my_cloud_data() from public, anon;
grant execute on function public.delete_my_cloud_data() to authenticated;
