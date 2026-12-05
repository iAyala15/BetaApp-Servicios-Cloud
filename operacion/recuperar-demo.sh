#!/bin/sh
# Ejecutar dentro del servicio postgres. Solo opera sobre una base temporal nueva.
set -eu
export PGUSER="$POSTGRES_USER"
destino="verificacion_$$"
archivo=$(mktemp)
createdb "$destino"
trap 'dropdb "$destino"; rm -f "$archivo"' EXIT
inicio=$(date +%s)
pg_dump -Fc -f "$archivo" "$POSTGRES_DB"
pg_restore --exit-on-error --single-transaction -d "$destino" "$archivo"
psql -X -v ON_ERROR_STOP=1 -d "$destino" -c 'SELECT count(*) AS cortes_restaurados FROM corte;'
echo "Segundos de copia y restauracion: $(( $(date +%s) - inicio ))"
