BEGIN;
DO $demo$
DECLARE
    camp campana%ROWTYPE;
    dia proceso_diario%ROWTYPE;
    planta bigint;
    maquina_demo bigint;
    kato_demo bigint;
    variedad_demo bigint;
    corte_demo bigint;
    marca uuid;
    inicio time;
    fin time;
    jabas_demo integer;
    kilos_demo integer;
    personas integer;
    variedades text[] := ARRAY['Ventura','Biloxi','Emerald','Sekoya','Legacy'];
BEGIN
    IF current_setting('betaapp.campana_demo', true) = 'on' THEN
        PERFORM pg_advisory_xact_lock(25817492);
        INSERT INTO sede(nombre) VALUES ('Demo Railway') ON CONFLICT DO NOTHING;
        INSERT INTO campana(producto_id, sede_id, nombre, anio, fecha_inicio)
        SELECT p.id, s.id, 'Produccion demo Railway', extract(year FROM current_date), current_date
        FROM producto p CROSS JOIN sede s
        WHERE p.nombre='Arandano' AND p.activo AND s.nombre='Demo Railway' AND s.activa
        ON CONFLICT DO NOTHING;
        SELECT c.* INTO STRICT camp FROM campana c
        JOIN sede s ON s.id=c.sede_id JOIN producto p ON p.id=c.producto_id
        WHERE s.nombre='Demo Railway' AND s.activa AND p.nombre='Arandano' AND p.activo
          AND c.nombre='Produccion demo Railway' AND c.activa FOR UPDATE OF c;
        INSERT INTO proceso_diario(campana_id, fecha) VALUES(camp.id, camp.fecha_inicio)
        ON CONFLICT DO NOTHING;
        SELECT * INTO STRICT dia FROM proceso_diario WHERE campana_id=camp.id
          AND fecha=camp.fecha_inicio AND estado='ABIERTO' FOR UPDATE;
    ELSE
        SELECT * INTO STRICT camp FROM campana WHERE id = 1 AND activa FOR UPDATE;
        SELECT * INTO STRICT dia FROM proceso_diario WHERE id = 1 AND campana_id = camp.id AND estado = 'ABIERTO' FOR UPDATE;
    END IF;
    PERFORM set_config('betaapp.proceso_ejemplos', dia.id::text, false);
    INSERT INTO planta_proceso(sede_id,nombre) VALUES (camp.sede_id,'Planta demo') ON CONFLICT DO NOTHING;
    SELECT id INTO STRICT planta FROM planta_proceso WHERE sede_id=camp.sede_id AND lower(nombre)='planta demo' AND activa;
    FOR i IN 1..5 LOOP
        marca := md5('betaapp-local-cinco-' || dia.id || '-' || i)::uuid;
        IF EXISTS (SELECT 1 FROM corte WHERE cliente_uuid=marca) THEN CONTINUE; END IF;
        inicio := time '07:00' + (i-1)*interval '1 hour';
        fin := inicio + interval '1 hour';
        IF EXISTS (SELECT 1 FROM corte WHERE proceso_diario_id=dia.id AND hora_inicio<fin AND hora_fin>inicio) THEN
            RAISE EXCEPTION 'Ya existe un corte entre % y %. Carga cancelada para proteger los registros existentes.', inicio, fin;
        END IF;
        jabas_demo := 8 + 2*i;
        kilos_demo := 12*jabas_demo;
        personas := 2 + i;
        INSERT INTO maquina(campana_id,planta_id,nombre,orden) VALUES(camp.id,planta,'Demo M0'||i,i) ON CONFLICT DO NOTHING;
        SELECT id INTO STRICT maquina_demo FROM maquina WHERE campana_id=camp.id AND planta_id=planta AND nombre='Demo M0'||i AND activo;
        INSERT INTO maquina_kato(maquina_id,nombre,orden) VALUES(maquina_demo,'Demo K0'||i,1) ON CONFLICT DO NOTHING;
        SELECT id INTO STRICT kato_demo FROM maquina_kato WHERE maquina_id=maquina_demo AND nombre='Demo K0'||i AND activo;
        INSERT INTO variedad(producto_id,nombre,orden) VALUES(camp.producto_id,'Demo '||variedades[i],i) ON CONFLICT DO NOTHING;
        SELECT id INTO STRICT variedad_demo FROM variedad WHERE producto_id=camp.producto_id AND nombre='Demo '||variedades[i] AND activo;
        INSERT INTO materia_prima_plan(proceso_diario_id,variedad_id,fecha_cosecha,jabas_plan,kilos_plan,orden)
        VALUES(dia.id,variedad_demo,dia.fecha,jabas_demo,kilos_demo,i) ON CONFLICT DO NOTHING;
        INSERT INTO corte(proceso_diario_id,numero_corte,hora_inicio,hora_fin,fecha_cosecha,observacion,jabas_total_calculado,peso_total_calculado,cliente_uuid)
        SELECT dia.id,coalesce(max(numero_corte),0)+1,inicio,fin,dia.fecha,'Ejemplo local '||i,jabas_demo,kilos_demo,marca
        FROM corte WHERE proceso_diario_id=dia.id RETURNING id INTO corte_demo;
        INSERT INTO corte_detalle(corte_id,maquina_id,maquina_kato_id,variedad_id,jabas,peso_total,empacadores,kg_por_empacador)
        VALUES(corte_demo,maquina_demo,kato_demo,variedad_demo,jabas_demo,kilos_demo,personas,round(kilos_demo::numeric/personas,2));
        INSERT INTO corte_maquina(corte_id,maquina_id) VALUES(corte_demo,maquina_demo);
    END LOOP;
END
$demo$;
COMMIT;
SELECT c.numero_corte, c.hora_inicio, m.nombre AS maquina, k.nombre AS kato, v.nombre AS variedad,
       d.jabas, d.peso_total AS kg, d.empacadores
FROM corte c JOIN corte_detalle d ON d.corte_id=c.id JOIN maquina m ON m.id=d.maquina_id
JOIN maquina_kato k ON k.id=d.maquina_kato_id JOIN variedad v ON v.id=d.variedad_id
WHERE c.proceso_diario_id=current_setting('betaapp.proceso_ejemplos')::bigint AND c.cliente_uuid IN
    (SELECT md5('betaapp-local-cinco-'||c.proceso_diario_id||'-'||i)::uuid FROM generate_series(1,5) i)
ORDER BY c.hora_inicio;
