-- Esquema mínimo que imita producción (Supabase) para probar la migración del portal de arquitectos.
-- Las funciones de seguridad (sesion_multiempresa_vigente, es_admin_empresa) son copia literal de producción.
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth; create schema erp_saas; create schema erp_control; create schema erp_multi;
grant usage on schema auth,erp_saas,erp_control,erp_multi,public to anon,authenticated,service_role;
create function auth.jwt() returns jsonb language sql stable as $$ select coalesce(nullif(current_setting('request.jwt.claims',true),''),'{}')::jsonb $$;
create function auth.uid() returns uuid language sql stable as $$ select nullif(auth.jwt()->>'sub','')::uuid $$;
create table auth.users(id uuid primary key,email text,email_confirmed_at timestamptz default now(),banned_until timestamptz);
create table auth.sessions(id uuid primary key,user_id uuid references auth.users,not_after timestamptz);
create table erp_saas.empresas(id uuid primary key,activa boolean not null default true);
create table erp_saas.roles_catalogo(clave text primary key,nombre text,descripcion text,permisos jsonb,habilitado boolean not null default false);
insert into erp_saas.roles_catalogo(clave,nombre,habilitado) values('admin','Administrador',true),('proyectos','Proyectos y obra',false),('contador','Contador',false);
create table erp_saas.membresias(empresa_id uuid references erp_saas.empresas(id),usuario_id uuid references auth.users(id),rol text references erp_saas.roles_catalogo(clave),activa boolean,creada_en timestamptz default now(),primary key(empresa_id,usuario_id));
create table erp_saas.modulos(codigo text primary key,habilitado boolean);
insert into erp_saas.modulos values('proyectos',true),('gastos',true);
create table erp_saas.plan_modulos(plan_codigo text,modulo_codigo text);
insert into erp_saas.plan_modulos values('basico','gastos'),('profesional','gastos'),('profesional','proyectos');
create table erp_saas.suscripciones(id uuid primary key default gen_random_uuid(),empresa_id uuid,plan_codigo text,estado text,inicio_periodo timestamptz,fin_periodo timestamptz);
create table erp_control.operadores(usuario_id uuid,activo boolean);
create table erp_control.auditoria(id bigserial,actor uuid not null,accion text not null,objetivo text not null,antes jsonb not null,despues jsonb not null,creado_en timestamptz default now());
create function erp_control.sesion_multiempresa_vigente() returns boolean language sql stable security definer set search_path to '' as $function$ select auth.uid() is not null and coalesce(auth.jwt()->>'aal','')='aal2' and exists(select 1 from auth.sessions s join auth.users u on u.id=s.user_id where s.user_id=auth.uid() and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now()) and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now())); $function$;
create function erp_multi.es_admin_empresa(p_empresa uuid) returns boolean language sql stable set search_path to '' as $function$ select erp_control.sesion_multiempresa_vigente() and exists(select 1 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join erp_saas.roles_catalogo r on r.clave=m.rol where m.empresa_id=p_empresa and m.usuario_id=auth.uid() and m.activa and e.activa and r.clave='admin' and r.habilitado); $function$;
grant execute on function erp_multi.es_admin_empresa(uuid) to authenticated;
create table erp_multi.proyectos(id text,empresa_id uuid,nombre text,codigo text,cliente_id text,cliente_nombre text,tipo text,estado text,ubicacion text,descripcion text,notas text,responsable text,fecha_inicio date,fecha_fin_estimada date,fecha_fin_real date,presupuesto numeric,monto_contratado numeric,capitulos jsonb,actividades jsonb,items jsonb,datos_app jsonb,created_at timestamptz default now(),primary key(empresa_id,id));
create table erp_multi.proveedores(id text,empresa_id uuid,nombre text,primary key(empresa_id,id));
create table erp_multi.ordenes_compra(id text,empresa_id uuid,numero text,fecha date,fecha_entrega date,proveedor_id text,proveedor text,proyecto_id text,proyecto text,lineas jsonb,total numeric,estado text,datos_app jsonb,primary key(empresa_id,id));
create table erp_multi.gastos(id text,empresa_id uuid,numero_documento text,fecha date,proveedor_id text,proyecto_id text,concepto text,monto numeric,estado text,oc_id text,renglon_id text,banco_id text,datos_app jsonb,primary key(empresa_id,id));
create table erp_multi.bitacora_obra(id text,empresa_id uuid,proyecto_id text,fecha date,tipo text,clima text,residente text,descripcion text,incidencias text,link_fotos text,personal text,avance numeric,created_at timestamptz default now(),datos_app jsonb,primary key(empresa_id,id));
create table public.identidad_empresa(empresa_id uuid primary key,datos jsonb);
-- RLS como en producción: solo administradores leen las tablas del ERP.
do $$ declare t text; begin
 foreach t in array array['proyectos','proveedores','ordenes_compra','gastos','bitacora_obra'] loop
  execute format('alter table erp_multi.%I enable row level security',t);
  execute format('grant select,insert,update,delete on erp_multi.%I to authenticated',t);
  execute format('create policy admin_only on erp_multi.%I for all to authenticated using (erp_multi.es_admin_empresa(empresa_id)) with check (erp_multi.es_admin_empresa(empresa_id))',t);
 end loop;
end $$;
-- Permisos de producción sobre erp_saas: solo lectura para authenticated (la membresía, filtrada a la propia).
grant select on erp_saas.empresas,erp_saas.membresias,erp_saas.roles_catalogo to authenticated;
alter table erp_saas.membresias enable row level security;
create policy propia on erp_saas.membresias for select to authenticated using (usuario_id=auth.uid());
-- Storage mínimo (sin políticas: los clientes no leen ni escriben objetos directamente).
create schema storage;
create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text references storage.buckets(id),name text,owner uuid,created_at timestamptz default now());
alter table storage.objects enable row level security;
grant usage on schema storage to authenticated;
grant select,insert on storage.objects to authenticated;
