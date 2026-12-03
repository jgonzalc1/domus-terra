# Respaldo independiente en macOS — Domus Terra ERP
## Qué hace
El instalador interactivo configura una tarea de usuario (LaunchAgent) diaria a las 19:00 hora local por defecto, modificable durante la instalación. Primero comprueba conexión TLS `verify-full`, genera un dump lógico cifrado del esquema public (41 tablas), lo descifra y comprueba su catálogo. Sólo si la primera copia se verifica registra la tarea. No necesita el ERP ni el navegador abierto. Requiere sesión de macOS iniciada, Mac encendido y destino accesible; no funciona si el equipo está apagado o sin red. Verificar diariamente el resultado. No hay purga automática.
## Preparación en el Mac
1. Elegir una carpeta privada existente en un disco externo o NAS; idealmente mantener además otra copia independiente. No guardar copias en GitHub ni en una carpeta pública. Una carpeta del mismo disco protege de ciertos fallos, no de pérdida del equipo.
2. Instalar Node.js y cliente PostgreSQL compatible con la versión del servidor. Si ya usa Homebrew: `brew install node libpq`. El instalador encuentra libpq en ambos prefijos habituales. Comprobar `node --version`; no se instala software automáticamente.
3. En Supabase, proyecto Domus Terra ERP, abrir **Database > Settings > SSL Configuration > Download Certificate**. Conservar el archivo en el Mac. En **Connect > Session pooler > View parameters**, anotar sólo el host y el usuario mostrado (por defecto postgres.fzbevtsxdqzskqfqanyi). Puerto 5432, base postgres. Usar la contraseña privada de PostgreSQL, no la del login del ERP; nunca pegarla en una URL de terminal, chat, GitHub o archivo público.
4. Descargar el ZIP de la rama main del repositorio y extraerlo (o clonar GitHub con Git si ya lo usa). Desde Terminal, situarse en la carpeta extraída con `cd`, por ejemplo arrastrando la carpeta a Terminal después de escribir `cd ` y Enter. Ejecutar:
   ```bash
   bash scripts/configurar-respaldo-mac.sh
   ```
5. Seguir las preguntas: ruta absoluta de destino y certificado (sin comillas), host, hora, contraseña PostgreSQL y frase de cifrado nueva (16+ caracteres) y confirmación. Contraseñas no visibles en Terminal. No usar sudo. El archivo de credenciales y la frase quedan en un directorio privado local con permisos 600, fuera del repositorio. Conservar una copia de la frase de cifrado en un gestor de contraseñas separado del equipo. Proteger el Mac con FileVault y bloqueo de sesión; credenciales locales no están integradas con Keychain.
## Comprobar
- El instalador debe decir OK: copia inicial cifrada comprobada y tarea diaria registrada. Debe existir un archivo .dterp en la carpeta elegida. No compartir el archivo ni la frase por chat.
- Comprobar la tarea:
  ```bash
  launchctl print "gui/$(id -u)/com.domusterra.erp.backup"
  ```
- Ejecutar manualmente la tarea registrada (sin duplicar una ejecución en progreso):
  ```bash
  launchctl kickstart "gui/$(id -u)/com.domusterra.erp.backup"
  ```
- Logs privados en `~/Library/Application Support/Domus Terra ERP/backup/logs/`. Revisar que se creó un nuevo archivo y que backup.log contiene OK; backup-error.log contiene fallos sin credenciales. La verificación local de AES-GCM y catálogo no sustituye una restauración en entorno aislado.
- Si falla la primera copia, no se registra la tarea. El instalador no sobrescribe una configuración existente; revisar logs/ca/host/versión de cliente y solicitar ayuda, conservando archivos y secretos. No reiniciar contraseñas de producción sin autorización.
- Para pausar el calendario (no borra copias ni configuración), usar `launchctl bootout "gui/$(id -u)/com.domusterra.erp.backup"`. Para reanudar, usar `launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.domusterra.erp.backup.plist"`. No usar sudo.
## Alcance y estado
En la máquina de desarrollo se verificó la sintaxis de Bash, generación y lectura de plist (20 comprobaciones), y 9 pruebas de cifrado/descifrado/alteración. No se ha ejecutado launchctl ni conexión real en un Mac; el usuario debe configurar y verificar el primer respaldo. H05 no se cierra hasta comprobar copia externa persistente y recuperación independiente. El dump no incluye Auth, Storage, binarios, ni configuración de plataforma; se planifica aparte. El plan Free se conserva.
