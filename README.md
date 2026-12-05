# BetaApp · Servicios Cloud

## Arranque en Windows

Con Docker Desktop en modo de contenedores Linux y Compose v2, descomprime el ZIP, abre PowerShell en la carpeta que contiene este README y ejecuta:

```powershell
powershell -ExecutionPolicy Bypass -File .\iniciar.ps1
```

La primera compilación descarga imágenes y dependencias. El script crea las claves locales en .env. Conserva ese archivo mientras uses el mismo volumen. Abre http://localhost:4200 y consulta http://localhost:4200/salud para ver el estado de la API y sus dependencias. La demo solo escucha en el equipo local.

## Prueba del flujo principal

1. En una instalación nueva utiliza la cuenta de demostración documentada en la migración V3 del backend. Revisa las cuentas iniciales antes de cualquier despliegue público.
2. Selecciona el producto, configura una campaña y abre un proceso diario. Completa la materia prima y los datos de máquina o variedad necesarios para ese proceso.
3. Registra un corte por hora. Anota el identificador del proceso, la hora, las jabas y el total mostrado. Confirma que la cola de sincronización se vació.
4. Ejecuta `docker compose down` y vuelve a correr el script de inicio. En una ventana privada inicia sesión, abre el mismo proceso y comprueba los valores. La ventana privada evita confundir la caché offline con la persistencia en PostgreSQL. La opción `down -v` elimina el volumen.

## Arquitectura local

El navegador abre Angular en Nginx. Las solicitudes a /api llegan por la misma dirección y Nginx las distribuye entre las réplicas de Spring Boot. La API usa JDBC en la red privada de datos. PostgreSQL 16 conserva sus datos en un volumen y Flyway aplica las migraciones al iniciar. El frontend solo participa en la red web. El backend comparte ambas redes. Railway conserva sus Dockerfiles y su configuración por servicio.

## Evidencias para el avance

Ejecuta estos bloques desde esta carpeta. Las mediciones corresponden a tu equipo.

```powershell
docker compose ps
docker compose logs --tail 80 backend postgres
.\operacion\medir.ps1 -Muestras 30
docker compose up -d --scale backend=2 --wait
.\operacion\medir.ps1 -Muestras 30
```

Compara disponibilidad, latencia media y respuestas fallidas del endpoint de salud con una y dos instancias. La columna replica permite comprobar si atendieron ambas. El script alerta ante fallos o una media superior a un segundo. Esta prueba mide salud y distribución de solicitudes. Para medir el registro de producción usa los tiempos del flujo autenticado.

Para probar recuperación de una réplica con dos en marcha, detén una con `docker stop <ID>` usando el ID de `docker compose ps -q backend`. Ejecuta el medidor durante la incidencia desde otra consola. Recupera la capacidad con `docker compose up -d --scale backend=2 --wait`. Para volver a una réplica usa el mismo comando con `backend=1`.

## Ensayo de restauración

Con al menos un corte sincronizado y sin escrituras durante la comparación, ejecuta:

```powershell
docker compose exec -T postgres psql -U betaapp -d avance_produccion -c "SELECT count(*) FROM corte"
docker compose cp operacion/recuperar-demo.sh postgres:/tmp/recuperar-demo.sh
docker compose exec -T postgres sh /tmp/recuperar-demo.sh
```

El ensayo crea un respaldo lógico y lo restaura en una base temporal. Compara los conteos y conserva la salida con el tiempo real. El ensayo elimina la copia temporal al finalizar. Como objetivos de demostración se proponen 5 minutos para recuperar el servicio y hasta 15 minutos de pérdida aceptable de registros. Cumplir el segundo objetivo requeriría respaldos persistentes cada 15 minutos en almacenamiento independiente. El tiempo de esta prueba corresponde a copia y restauración local, y la recuperación completa requiere verificar también el acceso de los usuarios.
