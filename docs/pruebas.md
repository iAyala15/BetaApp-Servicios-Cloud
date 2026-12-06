# Pruebas de aceptación

Usar un proyecto Railway de demostración o una copia dedicada bajo control del equipo. Registrar versión, fecha, región, número de réplicas, duración y responsable. Consultar el [registro de evidencias](../evidencias/README.md). Acordar una ventana sin escrituras para el ensayo de restauración.

## E-01 y E-02 · arranque y flujo de producción

Abre el endpoint HTTPS `/actuator/health` del backend. Captura HTTP 200, la respuesta UP y el estado de los servicios. Abre Angular, inicia sesión, selecciona la campaña de demostración y su proceso diario. Registra y guarda un corte nuevo en un horario libre. Comprueba el número, las jabas y el peso en el reporte. Captura la operación y su resultado.

Para sembrar la campaña **Produccion demo Railway**, configura una clave SSH registrada en Railway, vincula el proyecto y ejecuta desde la raíz del clon:

```powershell
npx.cmd --yes @railway/cli ssh config --service Postgres --alias betaapp-postgres
$sql = Get-Content -Raw -ErrorAction Stop .\operacion\cargar-cinco-ejemplos.sql
("SET betaapp.campana_demo = 'on';`n" + $sql) |
    ssh.exe -T betaapp-postgres 'psql -X -v ON_ERROR_STOP=1 -U $POSTGRES_USER -d $POSTGRES_DB'
```

La operación espera las migraciones aplicadas y devuelve COMMIT y cinco filas. El SQL identifica de forma estable sus cortes para permitir reintentos.

## E-03 · persistencia

Anota el identificador y valores de un corte en Railway. Redespliega solo el backend, espera estado activo e ingresa de nuevo en una ventana privada. Recupera el mismo proceso y compara el corte. Documenta el volumen asociado a PostgreSQL. En una copia local, la prueba adicional de Compose se ejecuta con `docker compose down` y `iniciar.ps1`, conservando el volumen.

## E-04 y E-05 · monitoreo y escalamiento

Desde PowerShell y la raíz del repositorio, cambia el dominio por el de tu backend si usas una copia del despliegue:

```powershell
$url = 'https://betaapp-servicios-cloud-production.up.railway.app/actuator/health'
.\operacion\medir.ps1 -Url $url -Muestras 30 -Csv .\evidencias\E-04-salud-railway.csv
```

El CSV registra fecha, HTTP, disponibilidad individual, latencia y el identificador Railway cuando el servidor lo devuelve. La disponibilidad y tasa de errores tienen como denominador las muestras de la serie. El código 0 corresponde a una solicitud sin respuesta HTTP registrada. La latencia media incluye los intentos fallidos. El script emite alerta ante cualquier error o latencia media mayor a 1000 ms. Es muestreo puntual, con un cliente secuencial, y mide el endpoint de salud.

En Railway toma una serie con una réplica y otra con dos desde la configuración del backend, si tu plan lo admite. Usa el mismo número de muestras, equipo y región. Guarda ambas como E-05, con la captura de réplicas y el reparto observado en los logs si se puede atribuir cada petición. Si faltan identificadores por réplica, declara el reparto pendiente. Compose permite medirlo con `docker compose up -d --scale backend=2 --wait` y el encabezado de réplica del proxy local. Conserva separado el resultado obtenido en cada entorno.

## E-06 · falla controlada

En una copia de ensayo Railway, mide salud mientras reinicias el despliegue del backend en una ventana autorizada. Registra hora, respuestas fallidas y tiempo hasta la primera secuencia de tres respuestas UP. Un reinicio prueba recuperación del servicio. Para demostrar tolerancia ante pérdida de una instancia individual, usa dos réplicas y detén solo una en Compose con `docker stop <ID>`, identificada con `docker compose ps -q backend`. Recupera la segunda con `docker compose up -d --scale backend=2 --wait`. Indica si la falla provocó interrupción y durante cuánto tiempo.

## E-07 · restauración y objetivos

En el PostgreSQL de demostración de Railway con `betaapp-postgres` configurado, desde PowerShell:

```powershell
cmd.exe /d /c 'ssh.exe -T betaapp-postgres sh -s < operacion\recuperar-demo.sh' |
    Tee-Object -FilePath .\evidencias\E-07-restore-railway.txt
```

El ensayo restaura un respaldo real en una base temporal, compara la tabla `corte` y elimina la copia temporal. La cuenta debe poder crear bases. En Compose se puede ejecutar el mismo script dentro del servicio Postgres.

Objetivo académico **RTO ≤ 5 min**, para limitar la interrupción del reporte, y **RPO ≤ 15 min**, para limitar la pérdida a una fracción de un corte por hora. El script registra los segundos de restauración y comprobación, además de una cota de antigüedad desde antes del respaldo hasta el incidente simulado. Un ensayo sin escrituras mide coincidencia de la tabla y cero cortes faltantes respecto del origen comprobado. El RTO integral requiere medir hasta que el usuario vuelva a consultar los datos y sostener un RPO operativo requiere comprobar una política periódica de respaldos independientes. Registra el valor observado y sus límites.

## E-08 y E-09 · infraestructura y aportes

Captura nombre de la red privada y volumen del Postgres en Railway sin revelar credenciales. Cada integrante agrega el enlace al commit real o a la evidencia del trabajo que realizó. Después de grabar, verifica el acceso al enlace de YouTube en incógnito.
