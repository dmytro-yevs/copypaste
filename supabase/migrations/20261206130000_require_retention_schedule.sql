-- ---------------------------------------------------------------------------
-- Schedule retention on projects where pg_cron became available after
-- `20260730120300_retention.sql` ran, which only warned without it.
--
-- `cron.schedule` is looked up as a function rather than through
-- `pg_extension`, so any installation that provides it is used. The schema
-- audit (`supabase/tests/01_schema_audit.sql`) fails while no active job
-- runs `private.enforce_retention()`: unscheduled retention keeps every row
-- and is a setup error, not a warning.
-- ---------------------------------------------------------------------------

do $do$
begin
    if not exists (select 1 from pg_extension where extname = 'pg_cron')
       and exists (select 1 from pg_available_extensions where name = 'pg_cron') then
        create extension pg_cron;
    end if;

    if to_regprocedure('cron.schedule(text,text,text)') is null then
        raise warning
            'pg_cron is not installed: retention is NOT scheduled and the schema audit '
            'fails until it is. Enable the pg_cron extension and re-run this migration.';
        return;
    end if;

    if exists (select 1 from cron.job where jobname = 'copypaste-retention') then
        perform cron.unschedule('copypaste-retention');
    end if;
    perform cron.schedule(
        'copypaste-retention',
        '17 * * * *',
        $cron$select private.enforce_retention()$cron$
    );
end
$do$;
