-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204141937 · ampliar_perfil_y_catalogo_roles_beta
alter table public.perfil_usuario
 add column apellido text not null default '' check (length(apellido)<=150),
 add column cargo text not null default '' check (length(cargo)<=120),
 add column foto text check (foto is null or (length(foto)<=700000 and foto ~ '^data:image/(png|jpeg|webp);base64,[A-Za-z0-9+/]+={0,2}$')),
 add column preferencias jsonb not null default '{}'::jsonb check (jsonb_typeof(preferencias)='object' and length(preferencias::text)<=2000 and (not (preferencias ? 'inicio') or preferencias->>'inicio' in ('dashboard','contabilidad','conectores')));
create table erp_saas.roles_catalogo (
 clave text primary key,
 nombre text not null,
 descripcion text not null,
 permisos jsonb not null check (jsonb_typeof(permisos)='array'),
 habilitado boolean not null default false
);
alter table erp_saas.roles_catalogo enable row level security;
revoke all on erp_saas.roles_catalogo from public, anon, authenticated;
grant select on erp_saas.roles_catalogo to authenticated;
create policy roles_catalogo_lectura on erp_saas.roles_catalogo for select to authenticated
using ((select auth.jwt()->>'aal')='aal2' and exists (select 1 from erp_saas.membresias m where m.usuario_id=(select auth.uid()) and m.activa));
insert into erp_saas.roles_catalogo(clave,nombre,descripcion,permisos,habilitado) values
('admin','Administrador','Acceso completo a los módulos operativos, configuración empresarial y auditoría.','["Administración y configuración","Contabilidad y tesorería","Ventas y proyectos","Compras e inventario","Recursos humanos y nómina","Respaldo y auditoría"]'::jsonb,true),
('contador','Contador','Gestiona la información contable y financiera; no administra usuarios ni modifica roles.','["Contabilidad y cierres","Bancos y tesorería","Cuentas por cobrar y pagar","Presupuestos y reportes financieros"]'::jsonb,false),
('ventas','Ventas','Gestiona clientes, prospectos, presupuestos y cotizaciones.','["Clientes y CRM","Cotizaciones y presupuestos comerciales","Seguimiento comercial"]'::jsonb,false),
('proyectos','Proyectos y obra','Gestiona ejecución de obra, seguimiento y control de proyectos asignados.','["Proyectos y bitácora de obra","Avances, licencias y entregas","Presupuesto y costos de sus proyectos"]'::jsonb,false),
('compras','Compras e inventario','Gestiona proveedores, órdenes y existencias sin acceder a información salarial.','["Proveedores","Órdenes de compra","Inventario y movimientos"]'::jsonb,false),
('rrhh','Recursos humanos','Gestiona empleados y nómina; acceso a información salarial restringido.','["Empleados y vacaciones","Planillas y nómina","Reportes de RR. HH."]'::jsonb,false),
('lector','Consulta / auditor','Acceso de consulta a módulos expresamente asignados, sin operaciones de escritura.','["Reportes autorizados","Consulta sin modificaciones"]'::jsonb,false),
('operador','Operador','Rol general heredado; requiere asignación específica antes de habilitarse.','["Operaciones autorizadas expresamente"]'::jsonb,false);
alter table erp_saas.membresias add constraint membresias_rol_catalogo_fk foreign key(rol) references erp_saas.roles_catalogo(clave);
alter table erp_saas.membresias drop constraint membresias_rol_check;
alter table erp_saas.membresias add constraint membresias_beta_solo_admin check (not activa or rol='admin');
create function public.erp_mi_contexto_rol() returns jsonb
language sql stable security invoker set search_path=pg_catalog
as $fn$
 select case when count(*)=1 then (jsonb_agg(jsonb_build_object('rol',r.clave,'nombre',r.nombre,'descripcion',r.descripcion,'permisos',r.permisos,'habilitado',r.habilitado,
 'catalogo',case when r.clave='admin' then (select jsonb_agg(jsonb_build_object('rol',c.clave,'nombre',c.nombre,'descripcion',c.descripcion,'permisos',c.permisos,'habilitado',c.habilitado) order by case when c.clave='admin' then 0 else 1 end,c.nombre) from erp_saas.roles_catalogo c) else '[]'::jsonb end))->0) else null end
 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join erp_saas.roles_catalogo r on r.clave=m.rol
 where m.usuario_id=auth.uid() and m.activa and e.activa and coalesce(auth.jwt()->>'aal','')='aal2';
$fn$;
revoke all on function public.erp_mi_contexto_rol() from public,anon,authenticated;
grant execute on function public.erp_mi_contexto_rol() to authenticated;
