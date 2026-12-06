DO $mock$
DECLARE
    c_clave   CONSTANT text := 'Demo2026!';
    c_dominio CONSTANT text := '@demo.betaagroindustrial.pe';

    v_hoy     date     := current_date;
    v_anio    smallint := extract(year FROM current_date)::smallint;
    v_sede    bigint;
    v_planta  bigint;
    v_sup     bigint[];

    v_prod        bigint;
    v_nombre      text;
    v_usa_kato    boolean;
    v_variedades  text[];
    v_kg_jaba     numeric[];
    v_prefijo     text;
    v_n_mod       int;
    v_filas       int;
    v_jabas_min   int;
    v_jabas_rango int;
    v_pers_min    int;
    v_pers_rango  int;

    v_camp   bigint;
    v_mid    bigint;
    v_kid    bigint;
    v_vid    bigint;
    v_maq    bigint[];
    v_kato   bigint[];
    v_var    bigint[];
    v_proc   bigint;
    v_corte  bigint;

    v_cfg int; v_i int; v_d int; v_h int; v_m int; v_k int;
    v_fecha    date;
    v_horas    int;
    v_almuerzo boolean;
    v_parada   boolean;
    v_vi       int;
    v_jabas    int;
    v_pers     int;
    v_peso     numeric;
    v_obs      text;
BEGIN

    SELECT id INTO v_sede FROM sede WHERE lower(nombre) = 'ica';
    IF v_sede IS NULL THEN
        INSERT INTO sede (nombre) VALUES ('Ica') RETURNING id INTO v_sede;
    END IF;

    SELECT id INTO v_planta FROM planta_proceso WHERE sede_id = v_sede AND activa ORDER BY orden, id LIMIT 1;
    IF v_planta IS NULL THEN
        INSERT INTO planta_proceso (sede_id, nombre, orden) VALUES (v_sede, 'Fresco', 1) RETURNING id INTO v_planta;
    END IF;

    INSERT INTO usuario (nombre_completo, email, password_hash, rol, activo, sede_id, todas_las_sedes)
    SELECT u.nombre, u.usuario || c_dominio, crypt(c_clave, gen_salt('bf', 10)), u.rol, TRUE, v_sede, FALSE
    FROM (VALUES
        ('Ana Torres Rojas',      'ana.torres',      'ADMIN'),
        ('Carlos Mendoza Paredes','carlos.mendoza',  'SUPERVISOR'),
        ('Lucía Quispe Huamán',   'lucia.quispe',    'SUPERVISOR'),
        ('Jorge Ramírez Soto',    'jorge.ramirez',   'SUPERVISOR'),
        ('María Castillo Flores', 'maria.castillo',  'OPERADOR')
    ) AS u(nombre, usuario, rol)
    ON CONFLICT (email) DO NOTHING;

    INSERT INTO usuario_permiso (usuario_id, permiso)
    SELECT u.id, p.permiso
    FROM usuario u
    CROSS JOIN LATERAL unnest(CASE u.rol
        WHEN 'ADMIN' THEN ARRAY[
            'PROCESOS_VER', 'PROCESOS_CREAR', 'PROCESOS_CERRAR', 'PROCESOS_REABRIR',
            'MATERIA_PRIMA_VER', 'MATERIA_PRIMA_EDITAR',
            'CORTES_VER', 'CORTES_CREAR', 'CORTES_EDITAR', 'CORTES_EDITAR_CERRADO', 'CORTES_AJUSTAR_TOTALES',
            'REPORTE_VER', 'CATALOGOS_ADMINISTRAR', 'SUPERVISORES_ADMINISTRAR']
        WHEN 'SUPERVISOR' THEN ARRAY[
            'PROCESOS_VER', 'PROCESOS_CREAR', 'PROCESOS_CERRAR', 'PROCESOS_REABRIR',
            'MATERIA_PRIMA_VER', 'MATERIA_PRIMA_EDITAR',
            'CORTES_VER', 'CORTES_CREAR', 'CORTES_EDITAR', 'CORTES_EDITAR_CERRADO', 'CORTES_AJUSTAR_TOTALES',
            'REPORTE_VER']
        ELSE ARRAY[
            'PROCESOS_VER', 'MATERIA_PRIMA_VER', 'CORTES_VER', 'CORTES_CREAR', 'REPORTE_VER']
        END) AS p(permiso)
    WHERE u.email LIKE '%' || c_dominio
    ON CONFLICT DO NOTHING;

    SELECT array_agg(id ORDER BY email) INTO v_sup
      FROM usuario WHERE rol = 'SUPERVISOR' AND email LIKE '%' || c_dominio;

    FOR v_cfg IN 1..2 LOOP
        IF v_cfg = 1 THEN
            SELECT id INTO v_prod FROM producto
             WHERE lower(nombre) IN ('arandano', 'arandanos', 'arándano', 'arándanos') AND activo
             ORDER BY id LIMIT 1;
            v_nombre      := 'Arándanos ' || v_anio || ' (demo)';
            v_usa_kato    := TRUE;
            v_variedades  := ARRAY['Ventura', 'Biloxi', 'Emerald', 'Sekoya Pop', 'Legacy'];
            v_kg_jaba     := ARRAY[12.00, 11.50, 12.40, 11.80, 10.90];
            v_prefijo     := 'Máquina ';
            v_n_mod       := 4;
            v_filas       := 2;
            v_jabas_min   := 6;   v_jabas_rango := 9;
            v_pers_min    := 4;   v_pers_rango  := 5;
        ELSE
            SELECT id INTO v_prod FROM producto
             WHERE plantilla_reporte = 'VID' AND activo
             ORDER BY id LIMIT 1;
            v_nombre      := 'Uva ' || v_anio || ' (demo)';
            v_usa_kato    := FALSE;
            v_variedades  := ARRAY['Sweet Globe', 'Crimson Seedless', 'Autumn Crisp', 'Red Globe', 'Allison'];
            v_kg_jaba     := ARRAY[8.50, 8.20, 8.40, 8.80, 8.30];
            v_prefijo     := 'Módulo ';
            v_n_mod       := 5;
            v_filas       := 1;
            v_jabas_min   := 22;  v_jabas_rango := 17;
            v_pers_min    := 12;  v_pers_rango  := 7;
        END IF;

        CONTINUE WHEN v_prod IS NULL;
        CONTINUE WHEN EXISTS (SELECT 1 FROM campana WHERE sede_id = v_sede AND nombre = v_nombre);

        INSERT INTO campana (producto_id, sede_id, nombre, anio, fecha_inicio, activa)
        VALUES (v_prod, v_sede, v_nombre, v_anio, v_hoy - 4,
                NOT EXISTS (SELECT 1 FROM campana WHERE producto_id = v_prod AND sede_id = v_sede AND activa))
        RETURNING id INTO v_camp;

        v_var := '{}';
        FOR v_i IN 1..array_length(v_variedades, 1) LOOP
            INSERT INTO variedad (producto_id, nombre, orden)
            VALUES (v_prod, v_variedades[v_i], v_i)
            ON CONFLICT (producto_id, nombre) DO NOTHING;
            SELECT id INTO v_vid FROM variedad WHERE producto_id = v_prod AND nombre = v_variedades[v_i];
            v_var := v_var || v_vid;
        END LOOP;

        v_maq  := '{}';
        v_kato := '{}';
        FOR v_m IN 1..v_n_mod LOOP
            INSERT INTO maquina (campana_id, planta_id, nombre, supervisor_id, orden)
            VALUES (v_camp, v_planta, v_prefijo || lpad(v_m::text, 2, '0'), v_sup[((v_m - 1) % 3) + 1], v_m)
            RETURNING id INTO v_mid;
            v_maq := v_maq || v_mid;

            IF v_usa_kato THEN
                FOR v_k IN 1..v_filas LOOP
                    INSERT INTO maquina_kato (maquina_id, nombre, orden)
                    VALUES (v_mid, 'Kato ' || v_m || CASE v_k WHEN 1 THEN 'A' ELSE 'B' END, v_k)
                    RETURNING id INTO v_kid;
                    v_kato := v_kato || v_kid;
                END LOOP;
            END IF;
        END LOOP;

        IF v_usa_kato THEN
            INSERT INTO observacion_rapida (producto_id, etiqueta, texto)
            VALUES (v_prod, 'Paro MP',        'Paro por espera de MP'),
                   (v_prod, 'Falla bandeja',  'Falla de caída de bandeja'),
                   (v_prod, 'Lluvia',         'Retraso de ingreso de MP por lluvia en campo'),
                   (v_prod, 'Cambio variedad','Cambio de variedad en la línea')
            ON CONFLICT DO NOTHING;
        ELSE
            INSERT INTO observacion_rapida (producto_id, etiqueta, texto)
            VALUES (v_prod, 'Paro MP',   'Paro por espera de MP'),
                   (v_prod, 'Limpieza',  'Limpieza del módulo'),
                   (v_prod, 'Cambio var','Cambio de variedad en el módulo')
            ON CONFLICT DO NOTHING;
        END IF;

        FOR v_d IN 0..4 LOOP
            v_fecha := v_hoy - (4 - v_d);
            v_horas := CASE WHEN v_d < 4 THEN 8 ELSE 5 END;

            INSERT INTO proceso_diario (campana_id, fecha, estado, proyeccion_jabas)
            VALUES (v_camp, v_fecha,
                    CASE WHEN v_d < 4 THEN 'CERRADO' ELSE 'ABIERTO' END,
                    CASE WHEN v_usa_kato THEN NULL ELSE 1000 + v_d * 20 END)
            RETURNING id INTO v_proc;

            FOR v_h IN 1..v_horas LOOP
                v_almuerzo := (v_h = 6);

                INSERT INTO corte (proceso_diario_id, numero_corte, hora_inicio, hora_fin, fecha_cosecha,
                                   jabas_total_calculado, peso_total_calculado, cliente_uuid)
                VALUES (v_proc, v_h, make_time(6 + v_h, 0, 0), make_time(7 + v_h, 0, 0), v_fecha, 0, 0,
                        md5('betaapp-mock-' || v_camp || '-' || v_d || '-' || v_h)::uuid)
                RETURNING id INTO v_corte;

                FOR v_m IN 1..v_n_mod LOOP

                    v_vi := ((v_m - 1 + v_d + CASE WHEN v_h > 5 THEN 1 ELSE 0 END) % array_length(v_var, 1)) + 1;

                    v_parada := (v_d = 2 AND v_h = 4 AND v_m = 3);

                    v_obs := CASE
                        WHEN v_parada THEN 'Paro por espera de MP'
                        WHEN v_d = 1 AND v_h = 3 AND v_m = 2 THEN
                            CASE WHEN v_usa_kato THEN 'Falla de caída de bandeja' ELSE 'Limpieza del módulo' END
                        WHEN v_d = 3 AND v_h = 2 AND v_m = 1 THEN 'Retraso de ingreso de MP por lluvia en campo'
                        ELSE NULL
                    END;

                    FOR v_k IN 1..v_filas LOOP
                        IF v_almuerzo OR v_parada THEN
                            v_jabas := 0;
                        ELSE
                            v_jabas := v_jabas_min
                                + ((hashtext('j' || v_d || '-' || v_h || '-' || v_m || '-' || v_k) & 2147483647) % v_jabas_rango);
                        END IF;

                        IF v_almuerzo THEN
                            v_pers := 0;
                        ELSE
                            v_pers := v_pers_min
                                + ((hashtext('p' || v_d || '-' || v_m || '-' || v_k) & 2147483647) % v_pers_rango);
                        END IF;

                        v_peso := round(v_jabas * v_kg_jaba[v_vi], 2);

                        INSERT INTO corte_detalle (corte_id, maquina_id, maquina_kato_id, variedad_id,
                                                   jabas, peso_total, empacadores, kg_por_empacador, orden)
                        VALUES (v_corte, v_maq[v_m],
                                CASE WHEN v_usa_kato THEN v_kato[(v_m - 1) * v_filas + v_k] END,
                                v_var[v_vi], v_jabas, v_peso, v_pers,
                                CASE WHEN v_pers > 0 THEN round(v_peso / v_pers, 2) ELSE 0 END,
                                (v_m - 1) * v_filas + v_k);
                    END LOOP;

                    INSERT INTO corte_maquina (corte_id, maquina_id, supervisor_id, observacion, almuerzo)
                    VALUES (v_corte, v_maq[v_m], v_sup[((v_m + v_d + (v_h - 1) / 3) % 3) + 1], v_obs, v_almuerzo);
                END LOOP;
            END LOOP;

            UPDATE corte c
               SET jabas_total_calculado = s.jabas,
                   peso_total_calculado  = s.peso
              FROM (SELECT cd.corte_id, sum(cd.jabas) AS jabas, sum(cd.peso_total) AS peso
                      FROM corte_detalle cd
                      JOIN corte ct ON ct.id = cd.corte_id
                     WHERE ct.proceso_diario_id = v_proc
                     GROUP BY cd.corte_id) s
             WHERE c.id = s.corte_id;

            INSERT INTO materia_prima_plan (proceso_diario_id, variedad_id, fecha_cosecha, jabas_plan, kilos_plan, orden)
            SELECT v_proc, x.variedad_id, v_fecha,
                   x.jabas + x.sobrante,
                   round((x.jabas + x.sobrante) * v_kg_jaba[array_position(v_var, x.variedad_id)], 2),
                   row_number() OVER (ORDER BY x.variedad_id)
              FROM (SELECT cd.variedad_id,
                           sum(cd.jabas) AS jabas,
                           CASE WHEN v_d < 4
                                THEN 20 + ((hashtext('mp' || v_d || '-' || cd.variedad_id) & 2147483647) % 40)
                                ELSE 120 END AS sobrante
                      FROM corte_detalle cd
                      JOIN corte ct ON ct.id = cd.corte_id
                     WHERE ct.proceso_diario_id = v_proc
                     GROUP BY cd.variedad_id) x;
        END LOOP;

        RAISE NOTICE 'Mock data: campana "%" cargada (id %).', v_nombre, v_camp;
    END LOOP;
END
$mock$;
