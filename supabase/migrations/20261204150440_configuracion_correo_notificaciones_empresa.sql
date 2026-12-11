-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204150440 · configuracion_correo_notificaciones_empresa
alter table public.identidad_empresa
 add constraint identidad_empresa_correo_notificaciones_check check (
   not (datos ? 'correoNotificaciones') or (
     jsonb_typeof(datos->'correoNotificaciones')='object'
     and (datos->'correoNotificaciones') ?& array['remitente','replyTo','firma']
     and ((datos->'correoNotificaciones') - array['remitente','replyTo','firma'])='{}'::jsonb
     and jsonb_typeof(datos->'correoNotificaciones'->'remitente')='string'
     and length(datos->'correoNotificaciones'->>'remitente') between 1 and 120
     and (datos->'correoNotificaciones'->>'remitente') !~ '[[:cntrl:]]'
     and jsonb_typeof(datos->'correoNotificaciones'->'replyTo')='string'
     and length(datos->'correoNotificaciones'->>'replyTo') between 3 and 254
     and (datos->'correoNotificaciones'->>'replyTo') ~ '^[A-Za-z0-9.!_%+_-]+@[A-Za-z0-9.-]+[.][A-Za-z]{2,63}$'
     and jsonb_typeof(datos->'correoNotificaciones'->'firma')='string'
     and length(datos->'correoNotificaciones'->>'firma') <= 2000
   )
 );
update public.identidad_empresa
 set datos=jsonb_set(datos,'{correoNotificaciones}',jsonb_build_object(
   'remitente',datos->>'nombreEmpresa',
   'replyTo',datos->>'email',
   'firma',concat('Atentamente,',chr(10),datos->>'nombreEmpresa',chr(10),datos->>'email')
 ),true),updated_at=now()
 where not (datos ? 'correoNotificaciones')
 and datos->>'nombreEmpresa'='Domus Terra'
 and datos->>'email'='info@domusterragt.com';
