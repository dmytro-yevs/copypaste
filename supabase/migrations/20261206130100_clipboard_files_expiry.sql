-- ---------------------------------------------------------------------------
-- clipboard-files: expiry that does not depend on the uploading device, and an
-- object count that answers only for the caller's own account.
--
-- Storage removes an object's bytes only through its API; a SQL delete from
-- `storage.objects` would leave them behind. So the server decides which of
-- the caller's objects are expired, by its own clock, and every signed-in
-- device of the account deletes those through the API
-- (`modules/supabase/src/files.rs`). An upload no longer outlives a device
-- that never comes back.
-- ---------------------------------------------------------------------------

-- Objects follow the 24-hour row TTL; the extra hour covers an upload that
-- spans the boundary. Invoker rights: the select policy on `storage.objects`
-- already confines the caller to its own folder.
create or replace function public.expired_clipboard_files(max_names integer default 1000)
    returns table (name text)
    language sql stable security invoker
    set search_path = ''
    as $$
    select o.name
      from storage.objects o
     where o.bucket_id = 'clipboard-files'
       and (storage.foldername(o.name))[1] = (select auth.uid())::text
       and o.created_at < now() - interval '25 hours'
     order by o.created_at, o.name
     limit greatest(least(max_names, 1000), 0)
$$;
revoke all on function public.expired_clipboard_files(integer) from public, anon;
grant execute on function public.expired_clipboard_files(integer) to authenticated;

-- The insert policy passes the caller's own id. Any other account counts as
-- empty, so the owner's rights reveal nothing about other accounts.
create or replace function clipboard_files.object_count(account uuid) returns bigint
    language sql stable security definer
    set search_path = ''
    as $$
    select count(*)
    from storage.objects
    where bucket_id = 'clipboard-files'
      and account = (select auth.uid())
      and (storage.foldername(name))[1] = account::text
$$;
