-- How an account's sync passphrase is stretched, and a check value that only
-- the key derived from the right passphrase reproduces. One row per account.
-- The server sees a parameter-set number and an HKDF output of the key; the
-- check binds that number, so a descriptor rewritten to a weaker set fails to
-- verify instead of weakening the key. Accounts without a row use set 1.
create table public.sync_key_descriptors (
    user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
    kdf smallint not null check (kdf between 1 and 1000),
    key_check text not null check (key_check ~ '^[0-9a-f]{64}$')
);
alter table public.sync_key_descriptors enable row level security;
alter table public.sync_key_descriptors force row level security;
revoke all on public.sync_key_descriptors from public, anon, authenticated;
grant select on public.sync_key_descriptors to authenticated;
grant insert(kdf, key_check), update(kdf, key_check)
    on public.sync_key_descriptors to authenticated;
create policy sync_key_descriptors_select on public.sync_key_descriptors
    for select to authenticated using (user_id = (select auth.uid()));
create policy sync_key_descriptors_insert on public.sync_key_descriptors
    for insert to authenticated with check (user_id = (select auth.uid()));
create policy sync_key_descriptors_update on public.sync_key_descriptors
    for update to authenticated using (user_id = (select auth.uid()))
    with check (user_id = (select auth.uid()));
