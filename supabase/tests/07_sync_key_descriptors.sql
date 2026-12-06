-- The sync key descriptor is one row per account, written only by its owner.
\set ON_ERROR_STOP on
begin;
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
insert into public.sync_key_descriptors(kdf, key_check) values (2, repeat('a', 64));
insert into public.sync_key_descriptors(kdf, key_check) values (2, repeat('b', 64))
on conflict (user_id) do update set kdf = excluded.kdf, key_check = excluded.key_check;
do $$ begin
    if (select count(*) from public.sync_key_descriptors) <> 1
       or (select key_check from public.sync_key_descriptors) <> repeat('b', 64) then
        raise exception 'The descriptor was not replaced in place';
    end if;
    begin
        insert into public.sync_key_descriptors(user_id, kdf, key_check)
        values ('22222222-2222-4222-8222-222222222222', 1, repeat('c', 64));
        raise exception 'Descriptor account ownership was writable';
    exception when insufficient_privilege then null;
    end;
    begin
        update public.sync_key_descriptors set key_check = 'not hex';
        raise exception 'A malformed check value was accepted';
    exception when check_violation then null;
    end;
end $$;
set local request.jwt.claim.sub = '22222222-2222-4222-8222-222222222222';
do $$ begin
    if exists(select 1 from public.sync_key_descriptors) then
        raise exception 'Descriptors leaked across accounts';
    end if;
end $$;
update public.sync_key_descriptors set kdf = 1;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
do $$ begin
    if (select kdf from public.sync_key_descriptors) <> 2 then
        raise exception 'Another account changed the descriptor';
    end if;
    begin
        delete from public.sync_key_descriptors;
        raise exception 'A descriptor could be deleted';
    exception when insufficient_privilege then null;
    end;
end $$;
set local role anon;
do $$ begin
    begin
        perform 1 from public.sync_key_descriptors;
        raise exception 'Anonymous descriptor reads were allowed';
    exception when insufficient_privilege then null;
    end;
end $$;
reset role;
do $$ begin
    if not exists(select 1 from pg_class where oid = 'public.sync_key_descriptors'::regclass
                  and relrowsecurity and relforcerowsecurity) then
        raise exception 'Descriptor RLS is not forced';
    end if;
end $$;
rollback;
\echo '07_sync_key_descriptors: ok'
