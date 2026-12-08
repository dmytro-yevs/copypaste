-- Space key announcements are per account, immutable and bounded.
\set ON_ERROR_STOP on
begin;
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
insert into public.space_key_announcements(epoch, signer, statement)
values (0, 'mac', '{"epoch":0}'), (1, 'mac', '{"epoch":1}');
insert into public.space_key_announcements(epoch, signer, statement)
values (1, 'mac', '{"epoch":"again"}')
on conflict (user_id, epoch, signer) do nothing;
do $$ begin
    if (select count(*) from public.space_key_announcements) <> 2
       or (select statement from public.space_key_announcements where epoch = 1) <> '{"epoch":1}' then
        raise exception 'Announcement inserts were not idempotent';
    end if;
    begin
        update public.space_key_announcements set statement = 'tampered';
        raise exception 'Announcements were mutable';
    exception when insufficient_privilege then null;
    end;
    begin
        insert into public.space_key_announcements(user_id, epoch, signer, statement)
        values ('22222222-2222-4222-8222-222222222222', 1, 'mac', 's');
        raise exception 'Announcement account ownership was writable';
    exception when insufficient_privilege then null;
    end;
    begin
        insert into public.space_key_announcements(epoch, signer, statement)
        values (2, 'bad id', 's');
        raise exception 'An invalid signer was accepted';
    exception when check_violation then null;
    end;
    begin
        insert into public.space_key_announcements(epoch, signer, statement)
        values (2, 'mac', repeat('s', 4097));
        raise exception 'An oversized statement was accepted';
    exception when check_violation then null;
    end;
end $$;
set local request.jwt.claim.sub = '22222222-2222-4222-8222-222222222222';
do $$ begin
    if exists (select 1 from public.space_key_announcements) then
        raise exception 'Announcements leaked across accounts';
    end if;
end $$;
-- Another account's delete reaches nothing.
delete from public.space_key_announcements;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
delete from public.space_key_announcements where signer = 'mac' and epoch < 1;
do $$ begin
    if (select array_agg(epoch) from public.space_key_announcements) is distinct from array[1::bigint] then
        raise exception 'The owner could not remove its older epoch alone';
    end if;
end $$;
-- The quota holds whatever the writer names.
do $$ begin
    insert into public.space_key_announcements(epoch, signer, statement)
    select 100 + n, 'flood', 's' from generate_series(1, 1023) as n;
    begin
        insert into public.space_key_announcements(epoch, signer, statement)
        values (5000, 'flood', 's');
        raise exception 'The announcement quota was not enforced';
    exception when raise_exception then
        if sqlerrm <> 'Space key announcement quota exceeded' then
            raise;
        end if;
    end;
end $$;
set local role anon;
do $$ begin
    begin
        perform 1 from public.space_key_announcements;
        raise exception 'Anonymous announcement reads were allowed';
    exception when insufficient_privilege then null;
    end;
end $$;
reset role;
do $$ begin
    if not exists (select 1 from pg_class where oid = 'public.space_key_announcements'::regclass
                   and relrowsecurity and relforcerowsecurity) then
        raise exception 'Announcement RLS is not forced';
    end if;
end $$;
rollback;
\echo '09_space_key_announcements: ok'
