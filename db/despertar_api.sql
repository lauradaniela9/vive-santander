-- Mantiene despierta la API en Render con un ping cada 5 minutos desde Supabase.
-- Antes de ejecutarlo, habilita en Supabase: Database > Extensions -> pg_cron y pg_net.
-- Después pega este archivo completo en el SQL Editor y pulsa Run.

do $plataforma$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'despertar-api';
  perform cron.schedule(
    'despertar-api',
    '*/5 * * * *',
    $cmd$ select net.http_get(url := 'https://vive-santander-api.onrender.com/api/salud') $cmd$
  );
end
$plataforma$;

-- Comprobar que quedó programado:
--   select jobname, schedule, active from cron.job;
-- Ver las últimas ejecuciones:
--   select jobid, status, return_message, start_time from cron.job_run_details order by start_time desc limit 10;
