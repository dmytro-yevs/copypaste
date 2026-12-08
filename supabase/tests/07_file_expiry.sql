-- Expired file objects are named to their own account only, by the server's
-- clock, and the object count answers for no other account. Rolled back.
\set ON_ERROR_STOP on
begin;

insert into storage.objects (bucket_id, name, created_at) values
    ('clipboard-files', '11111111-1111-4111-8111-111111111111/0123456789abcdef0123456789abcdef/00000', now() - interval '26 hours'),
    ('clipboard-files', '11111111-1111-4111-8111-111111111111/fedcba9876543210fedcba9876543210/00000', now() - interval '1 hour'),
    ('clipboard-files', '22222222-2222-4222-8222-222222222222/0123456789abcdef0123456789abcdef/00000', now() - interval '26 hours');

set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
do $$
begin
    if array(select name from public.expired_clipboard_files())
       is distinct from array['11111111-1111-4111-8111-111111111111/0123456789abcdef0123456789abcdef/00000'] then
        raise exception 'expired objects were not named exactly: %',
            array(select name from public.expired_clipboard_files());
    end if;
    if clipboard_files.object_count('11111111-1111-4111-8111-111111111111') <> 2 then
        raise exception 'the caller''s own objects are not counted';
    end if;
    if clipboard_files.object_count('22222222-2222-4222-8222-222222222222') <> 0 then
        raise exception 'object_count answers for another account';
    end if;
end
$$;

reset role;
do $$
begin
    if has_function_privilege('anon', 'public.expired_clipboard_files(integer)', 'execute') then
        raise exception 'anon can list expired file objects';
    end if;
end
$$;

rollback;
