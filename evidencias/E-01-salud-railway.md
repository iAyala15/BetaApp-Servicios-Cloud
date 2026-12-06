# E-01 · Salud del backend en Railway

- Fecha de observación: 2026-12-05 06:42 (hora de Perú)
- Método: navegación directa en el navegador al endpoint público de Spring Boot Actuator.
- Endpoint: https://betaapp-servicios-cloud-production.up.railway.app/actuator/health
- Resultado observado: UP
- Grupos publicados: liveness y readiness.

~~~json
{"groups":["liveness","readiness"],"status":"UP"}
~~~

La captura de PowerShell aportada por Richard confirma HTTP/1.1 200 OK y el mismo cuerpo JSON. Su cabecera Date registra 2026-12-05 05:44:31 GMT (00:44:31 en Perú). Resultado de E-01: aprobado.

[Captura de PowerShell](E-01-salud-railway.png)
