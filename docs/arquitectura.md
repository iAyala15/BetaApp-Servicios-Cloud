# Arquitectura de BetaApp

## Railway · entorno de demostración

```mermaid
flowchart TD
  U["Operador y administrador"]
  P["Entrada HTTPS de Railway"]
  F["Frontend Angular servido por Nginx"]
  B["Backend Spring Boot y Flyway"]
  D["PostgreSQL por red privada"]
  V["Volumen persistente de Railway"]
  M["Actuator, métricas y logs de Railway"]
  R["Respaldo lógico y restauración temporal"]
  U -->|HTTPS| P
  P -->|Web| F
  P -->|API REST HTTPS con JWT| B
  B -->|JDBC interno| D
  D --> V
  B --> M
  D --> R
```

El navegador descarga Angular desde el frontend y llama por HTTPS al dominio del backend. CORS autoriza el origen del frontend. Railway encamina las solicitudes hacia el backend. El backend aplica migraciones Flyway y accede a Postgres por la red privada. La comprobación de salud interviene en el despliegue y el muestreo externo permite observar la disponibilidad después del arranque.

## Compose · entorno de reproducción

```mermaid
flowchart TD
  U["Navegador local"]
  O["medir.ps1, health checks y logs"]
  subgraph W["Red web"]
    N["Nginx y Angular"]
    B["Spring Boot, una o más réplicas"]
  end
  subgraph S["Red datos interna"]
    D["PostgreSQL 16"]
    V["Volumen datos"]
  end
  U -->|HTTP 127.0.0.1:4200| N
  O -->|GET /salud| N
  N -->|HTTP /api y /salud| B
  B -->|Interfaz en datos y JDBC 5432| D
  D --> V
```

El backend pertenece a ambas redes. Postgres participa solo en `datos` y carece de puerto publicado. Nginx descubre las réplicas mediante el DNS de Docker, aplica tiempos límite y devuelve `X-BetaApp-Replica`. En Railway, la distribución pertenece a la entrada de la plataforma y ese encabezado corresponde únicamente a Compose.

| Componente | Estado | Alcance |
|---|---|---|
| Angular, Nginx, Spring Boot, Flyway y Postgres | IMPLEMENTADO | Código y despliegue Railway reportado por el equipo, con demo de cinco cortes. |
| Red privada y volumen | IMPLEMENTADO | Configuración de Compose versionada. Verificación visual del volumen y red de Railway pendiente de adjuntar. |
| Salud y muestreo | IMPLEMENTADO | Actuator y script de sondeo. Ejecución trazable de la serie pendiente. |
| Escalamiento horizontal y disponibilidad ante falla | PARCIAL | Configuración compatible. Distribución y recuperación pendientes de medir. |
| Restauración lógica | PARCIAL | Script ejecutable en base temporal. Registro medido pendiente. |
| Diseño VPC con subredes y redundancia de zona | SIMULADO | Equivalencia de diseño del APF2. |
