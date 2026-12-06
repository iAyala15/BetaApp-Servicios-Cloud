# BetaApp · Servicios Cloud

Sistema web de avance de producción por hora. El entorno de demostración del proyecto final es **Railway**. Docker Compose queda disponible para reproducir la arquitectura y ensayar operaciones aisladas en Windows.

- [Aplicación en Railway](https://tranquil-warmth-production.up.railway.app/login)
- [Salud del backend en Railway](https://betaapp-servicios-cloud-production.up.railway.app/actuator/health)
- [Arquitectura](docs/arquitectura.md) · [Pruebas](docs/pruebas.md) · [Evidencias](evidencias/README.md) · [Guion de sustentación](docs/video.md)

## Desplegar en Railway desde GitHub

1. Clona la rama `main` o concede acceso al repositorio privado a quien vaya a desplegarlo. En Railway crea un proyecto y añade el servicio **Postgres** con volumen. Conserva el acceso a la BD por red privada.
2. Añade el repositorio como servicio **backend** con directorio raíz `/Project-BetaApp-main`. En Configuración como código indica `/Project-BetaApp-main/railway.json` si quieres aplicar ese archivo. Configura la ruta de salud `/actuator/health` en el servicio.
3. Crea las siguientes variables en el backend. Si el servicio de base de datos tiene otro nombre, usa ese nombre en las referencias. Genera un JWT_SECRET propio y almacénalo en Variables del backend.

| Variable | Valor |
|---|---|
| `SPRING_PROFILES_ACTIVE` | `prod` |
| `SPRING_DATASOURCE_URL` | `jdbc:postgresql://${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/${{Postgres.PGDATABASE}}` |
| `SPRING_DATASOURCE_USERNAME` | `${{Postgres.PGUSER}}` |
| `SPRING_DATASOURCE_PASSWORD` | `${{Postgres.PGPASSWORD}}` |
| `JWT_SECRET` | Secreto aleatorio único generado para este despliegue |
| `CORS_ALLOWED_ORIGINS` | Origen HTTPS exacto del frontend, sin ruta ni barra final |

4. Genera el dominio público HTTPS del backend. Añade el repositorio como segundo servicio con directorio raíz `/BETAPP---FRONTEND-ANGULAR-main`. Si usas configuración como código, indica `/BETAPP---FRONTEND-ANGULAR-main/railway.json`. Establece `API_URL` con el dominio HTTPS del backend seguido de `/api`. El Dockerfile usa el valor al compilar Angular. Genera el dominio del frontend y completa `CORS_ALLOWED_ORIGINS` en el backend. Aplica los cambios.
5. Verifica que el backend devuelva HTTP 200 y `status: UP`. Inicia sesión con una cuenta habilitada para la demo, creada y compartida por un canal privado. Rota las credenciales iniciales si tu despliegue las conserva.
6. Comprueba el flujo con los pasos de [pruebas](docs/pruebas.md). Para crear cinco cortes ficticios en tu base Railway, ejecuta [el SQL](operacion/cargar-cinco-ejemplos.sql) con el modo demo activado, como se indica allí.

## Reproducción con Docker Compose en Windows

Con Docker Desktop en modo Linux, Compose v2 y PowerShell, ejecuta desde la raíz del clon:

```powershell
powershell -ExecutionPolicy Bypass -File .\iniciar.ps1
curl.exe -i http://localhost:4200/salud
```

El script genera `.env` en el primer arranque. Conserva el archivo mientras uses el mismo volumen. La app local escucha en `http://localhost:4200`. Usa `docker compose down` para detenerla conservando datos. La opción `-v` elimina el volumen y se reserva para instalaciones descartables.

## Diagnóstico

| Síntoma | Comprobación |
|---|---|
| Login falla en Railway con CORS | Verifica el origen exacto en el backend y el `API_URL` de compilación del frontend. Revisa la URL y el estado HTTP en Network. |
| Backend no inicia en Railway | Revisa Deploy Logs, las referencias privadas a Postgres y la ruta de salud. |
| `/salud` local devuelve HTTP 400 | Reconfirma que el backend está sano con `docker compose ps`. Recrea el frontend con `docker compose up -d --no-deps --force-recreate --wait frontend` y vuelve a probar. En Railway usa `/actuator/health` del backend. |
| Datos demo ausentes en otro despliegue | Ejecuta el SQL en el Postgres de ese proyecto. El repositorio distribuye el script. Cada despliegue usa su propia base. |

## Secretos

Usa las variables de Railway y `.env.example` como referencia. Conserva `.env`, credenciales, tokens, respaldos y claves fuera de Git, capturas y video. Los valores de demostración históricos deben considerarse conocidos. Revisa y rota las cuentas iniciales activas antes de compartir acceso.
