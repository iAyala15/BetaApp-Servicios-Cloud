#!/bin/sh
# Ensayo aislado. Detener las escrituras durante la comparación.
set -eu
export PGUSER="$POSTGRES_USER"
archivo=$(mktemp)
destino="verificacion_$$"
limpiar() {
    rm -f "$archivo"
    if [ "${base_creada:-}" = si ]; then dropdb "$destino"; fi
}
trap limpiar EXIT

resumen() {
    psql -X -A -t -v ON_ERROR_STOP=1 -d "$1" -c "
        SELECT count(*), md5(coalesce(string_agg(row_to_json(c)::text, ',' ORDER BY c.id), ''))
        FROM corte c"
}

punto=$(date +%s)
origen=$(resumen "$POSTGRES_DB")
pg_dump -Fc -f "$archivo" "$POSTGRES_DB"
incidente=$(date +%s)
createdb "$destino"
base_creada=si
pg_restore --exit-on-error --single-transaction -d "$destino" "$archivo"
restaurado=$(resumen "$destino")
fin=$(date +%s)

printf 'Cortes en origen: %s\nCortes restaurados: %s\n' "${origen%%|*}" "${restaurado%%|*}"
if [ "$origen" != "$restaurado" ]; then
    echo 'ERROR: los cortes difieren entre origen y restauración' >&2
    exit 1
fi
echo 'Integridad de la tabla corte: coincide'
echo "RTO del ensayo (restaurar y validar): $((fin - incidente)) s"
echo "RPO del ensayo (cota de antigüedad al simular el incidente): $((incidente - punto)) s"
echo 'Cortes faltantes respecto del origen verificado: 0'
