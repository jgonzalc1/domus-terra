# Migraciones de Supabase

Esta carpeta refleja el historial aplicado en producción (`supabase_migrations.schema_migrations`).

- Los archivos con la cabecera `Exportada desde producción` se copiaron literalmente del historial de producción el 10 de diciembre de 2026. Solo documentan lo que ya estaba aplicado: no se deben volver a ejecutar.
- `20261203182000` a `20261203223000` y `20261205190526`, `20261205190711` existen en el repositorio pero no figuran con esas versiones en el historial de producción; su contenido se aplicó dentro de otras migraciones.
- Cualquier cambio nuevo de base de datos debe agregarse aquí, en una rama independiente, mediante Pull Request y con autorización expresa.
