-- Account removal reaches only the caller's rows and the caller's account.
-- Rolled back afterwards.
\set ON_ERROR_STOP on
begin;
set local role authenticated;

set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
insert into public.clipboard_items
    (item_id, ciphertext, nonce, content_type, created_at, deleted, origin_device_id, signature)
values ('alice-1', 'Y2lwaGVy', 'bm9uY2U=', 'text', 1700000000000, false, 'device-a',
        'c2lnbmF0dXJlLXBsYWNlaG9sZGVyLTAwMDAwMDAwMDAwMDA=');
insert into public.device_group_states(device_id, ciphertext, nonce)
values ('mac', 'sealed', repeat('A', 32));
insert into public.space_key_envelopes(epoch, sender, recipient, nonce, ciphertext)
values (1, 'mac', 'recovery', repeat('A', 32), 'sealed');
insert into public.space_key_announcements(epoch, signer, statement)
values (1, 'mac', 'signed');
insert into storage.objects (bucket_id, name) values
    ('clipboard-files', '11111111-1111-4111-8111-111111111111/0123456789abcdef0123456789abcdef/00000');

set local request.jwt.claim.sub = '22222222-2222-4222-8222-222222222222';
insert into public.clipboard_items
    (item_id, ciphertext, nonce, content_type, created_at, deleted, origin_device_id, signature)
values ('bob-1', 'Y2lwaGVy', 'bm9uY2U=', 'text', 1700000000000, false, 'device-b',
        'c2lnbmF0dXJlLXBsYWNlaG9sZGVyLTAwMDAwMDAwMDAwMDA=');
insert into public.device_group_states(device_id, ciphertext, nonce)
values ('pc', 'sealed', repeat('B', 32));
insert into public.space_key_envelopes(epoch, sender, recipient, nonce, ciphertext)
values (1, 'pc', 'recovery', repeat('B', 32), 'sealed');
insert into public.space_key_announcements(epoch, signer, statement)
values (1, 'pc', 'signed');
insert into storage.objects (bucket_id, name) values
    ('clipboard-files', '22222222-2222-4222-8222-222222222222/0123456789abcdef0123456789abcdef/00000');

-- The file list and the purge see only the caller.
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
do $$ begin
    if (select array_agg(name) from public.cloud_file_names())
       is distinct from array['11111111-1111-4111-8111-111111111111/0123456789abcdef0123456789abcdef/00000'] then
        raise exception 'The file list is not the caller''s own';
    end if;
end $$;
do $$ begin perform public.delete_my_cloud_data(); end $$;

reset role;
do $$ begin
    if exists (select 1 from public.clipboard_items where user_id = '11111111-1111-4111-8111-111111111111')
       or exists (select 1 from public.device_group_states where user_id = '11111111-1111-4111-8111-111111111111')
       or exists (select 1 from public.space_key_envelopes where user_id = '11111111-1111-4111-8111-111111111111')
       or exists (select 1 from public.space_key_announcements where user_id = '11111111-1111-4111-8111-111111111111') then
        raise exception 'The purge left rows of the caller';
    end if;
    if (select count(*) from public.clipboard_items where user_id = '22222222-2222-4222-8222-222222222222') <> 1
       or (select count(*) from public.device_group_states where user_id = '22222222-2222-4222-8222-222222222222') <> 1
       or (select count(*) from public.space_key_envelopes where user_id = '22222222-2222-4222-8222-222222222222') <> 1
       or (select count(*) from public.space_key_announcements where user_id = '22222222-2222-4222-8222-222222222222') <> 1 then
        raise exception 'The purge reached another account';
    end if;
    if not exists (select 1 from auth.users where id = '11111111-1111-4111-8111-111111111111') then
        raise exception 'The purge deleted the account';
    end if;
end $$;

-- Neither the publishable key nor a session without a subject may call them.
set local role anon;
do $$ begin
    begin
        perform public.delete_my_cloud_data();
        raise exception 'Anonymous purge was allowed';
    exception when insufficient_privilege then null;
    end;
    begin
        perform public.delete_my_account();
        raise exception 'Anonymous account deletion was allowed';
    exception when insufficient_privilege then null;
    end;
end $$;
set local role authenticated;
set local request.jwt.claim.sub = '';
do $$ begin
    begin
        perform public.delete_my_cloud_data();
        raise exception 'A purge without an account was allowed';
    exception when insufficient_privilege then null;
    end;
end $$;

-- Deleting an account waits for its files to be gone, then removes that
-- account and its rows, nothing else.
set local request.jwt.claim.sub = '22222222-2222-4222-8222-222222222222';
do $$ begin
    begin
        perform public.delete_my_account();
        raise exception 'The account was deleted with its files left behind';
    exception when object_not_in_prerequisite_state then null;
    end;
end $$;
delete from storage.objects where name like '22222222-2222-4222-8222-222222222222/%';
do $$ begin perform public.delete_my_account(); end $$;
reset role;
do $$ begin
    if exists (select 1 from auth.users where id = '22222222-2222-4222-8222-222222222222') then
        raise exception 'The account was not deleted';
    end if;
    if exists (select 1 from public.clipboard_items where user_id = '22222222-2222-4222-8222-222222222222')
       or exists (select 1 from public.device_group_states where user_id = '22222222-2222-4222-8222-222222222222')
       or exists (select 1 from public.space_key_envelopes where user_id = '22222222-2222-4222-8222-222222222222')
       or exists (select 1 from public.space_key_announcements where user_id = '22222222-2222-4222-8222-222222222222') then
        raise exception 'Rows of the deleted account survived';
    end if;
    if not exists (select 1 from auth.users where id = '11111111-1111-4111-8111-111111111111') then
        raise exception 'Another account was deleted';
    end if;
end $$;

-- The definer functions pin their search path.
do $$ begin
    if exists (
        select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and p.proname in ('delete_my_cloud_data', 'delete_my_account')
          and (not p.prosecdef or not coalesce(p.proconfig, '{}') @> array['search_path=""'])
    ) then
        raise exception 'An account removal function is not a definer with a pinned search path';
    end if;
end $$;
rollback;
\echo '08_account_removal: ok'
