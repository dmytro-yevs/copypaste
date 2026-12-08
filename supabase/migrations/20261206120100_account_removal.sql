-- ---------------------------------------------------------------------------
-- Account removal: a signed-in user deletes their own cloud data, or their
-- account. The client contract is `crates/copypaste-cloud/src/rest/account.rs`.
--
-- Every function acts on `auth.uid()` alone and takes no argument, so no
-- caller can name another account. `anon` cannot execute any of them.
-- Storage refuses SQL deletes from `storage.objects`, so the client removes the
-- objects `cloud_file_names()` lists through the Storage API first.
-- ---------------------------------------------------------------------------

-- The caller's file objects, read under the caller's own storage policy.
create or replace function public.cloud_file_names()
    returns table (name text)
    language sql stable security invoker
    set search_path = ''
    as $$
    select o.name
    from storage.objects o
    where o.bucket_id = 'clipboard-files'
      and (storage.foldername(o.name))[1] = (select auth.uid())::text
    order by o.name
    limit 1024
$$;
revoke all on function public.cloud_file_names() from public, anon;
grant execute on function public.cloud_file_names() to authenticated;

-- Runs as its owner because a client cannot delete membership rows:
-- `device_group_states` grants no DELETE so that one device cannot erase
-- another's removal record. Deleting all of them is the account holder's call.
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
end;
$$;
revoke all on function public.delete_my_cloud_data() from public, anon;
grant execute on function public.delete_my_cloud_data() to authenticated;

-- Deleting the user also ends its GoTrue sessions and refresh tokens.
create or replace function public.delete_my_account()
    returns void
    language plpgsql security definer
    set search_path = ''
    as $$
declare
    account uuid := auth.uid();
begin
    if account is null then
        raise exception 'Sign in to delete the account' using errcode = '42501';
    end if;
    perform public.delete_my_cloud_data();
    delete from auth.users where id = account;
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
