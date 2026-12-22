-- ---------------------------------------------------------------------------
-- Account deletion refuses while the account still has file objects. Clients
-- delete them through the Storage API first; an upload from another device
-- that lands in between would otherwise outlive the account, and with no
-- signed-in device left nothing would ever expire it. The client lists and
-- deletes again on the next attempt.
-- ---------------------------------------------------------------------------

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
    if exists (
        select 1 from storage.objects o
        where o.bucket_id = 'clipboard-files'
          and (storage.foldername(o.name))[1] = account::text
    ) then
        raise exception 'Delete the cloud files first' using errcode = '55000';
    end if;
    perform public.delete_my_cloud_data();
    delete from auth.users where id = account;
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
