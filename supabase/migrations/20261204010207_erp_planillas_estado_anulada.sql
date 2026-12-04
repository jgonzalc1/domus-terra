-- Preserve annulled payroll and its detail. No changes to existing rows or policies.
alter table public.planillas drop constraint planillas_estado_check,
  add constraint planillas_estado_check check (estado in ('borrador','procesada','pagada','anulada'));
