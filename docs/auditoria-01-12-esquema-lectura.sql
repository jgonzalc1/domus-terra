-- Domus Terra: inspección exclusivamente de lectura. No ejecuta DDL ni DML.
-- No contiene información de clientes. Devuelve tipos, claves y políticas existentes.
select table_name,column_name,data_type,udt_name,is_nullable,column_default
from information_schema.columns
where table_schema='public' and table_name in (
 'clientes','proveedores','proyectos','cotizaciones','ingresos','gastos','cxc','cxp',
 'cuentas_bancarias','movimientos_bancarios','cuentas_contables','diario_contable',
 'presupuestos','presupuesto_items','articulos_inv','movimientos_inventario','pagos_cxp')
order by table_name,ordinal_position;

select n.nspname as schema_name,c.relname as tabla,con.conname as restriccion,
 pg_get_constraintdef(con.oid) as definicion
from pg_constraint con join pg_class c on con.conrelid=c.oid
join pg_namespace n on c.relnamespace=n.oid
where n.nspname in ('public','domus_saas') order by n.nspname,c.relname,con.conname;

select schemaname,tablename,policyname,permissive,roles,cmd,qual,with_check
from pg_policies where schemaname in ('public','domus_saas') order by schemaname,tablename,policyname;

select n.nspname as schema_name,c.relname as tabla,c.relrowsecurity as rls,c.relforcerowsecurity as force_rls
from pg_class c join pg_namespace n on c.relnamespace=n.oid
where n.nspname in ('public','domus_saas') and c.relkind in ('r','p') order by n.nspname,c.relname;
