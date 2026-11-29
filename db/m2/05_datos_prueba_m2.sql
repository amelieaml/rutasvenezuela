SET SERVEROUTPUT ON;

INSERT INTO Estado (nombreE) VALUES ('Distrito Capital');

INSERT INTO Municipio (nombreM, nombreE)
VALUES ('Libertador', 'Distrito Capital');

INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('San Bernardino', 'Libertador', 'Distrito Capital');

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital', 'operativo', 'S', 10.506083, -66.914639, 900.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'operativo', 'S', 10.511944, -66.912222, 920.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital', 'operativo', 'N', 10.499167, -66.898889, 895.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital', 'operativo', 'N', 10.525000, -66.885000, 1020.00);

-- M3: Usuario -> Visitante / Guia / Institucion (+ usuario 4 sin esos roles para probar rechazo)
INSERT INTO Usuario (id, contrasena) VALUES (1, 'pass_vis123');
INSERT INTO Usuario (id, contrasena) VALUES (2, 'pass_guia123');
INSERT INTO Usuario (id, contrasena) VALUES (3, 'pass_inst123');
INSERT INTO Usuario (id, contrasena) VALUES (4, 'pass_com123');

INSERT INTO Visitante (docIdentidad, nombres, apellidos, idUsuario)
VALUES ('V-20111222', 'Maria', 'Perez', 1);

INSERT INTO Guia (codLicencia, nroRegistro, tarifa, idUsuario)
VALUES ('LIC-001', 'REG-001', 25.00, 2);

INSERT INTO Institucion (rifI, denomOf, idUsuario)
VALUES ('G-20000001-1', 'Instituto Nacional de Turismo Caracas', 3);

COMMIT;

DECLARE
    v_via_plana   NUMBER;
    v_via_montana NUMBER;
    v_via_cerrada NUMBER;
    v_inc_vis     NUMBER;
    v_inc_inst    NUMBER;
    v_rec_1       NUMBER;
BEGIN
    -- 1. VIAS 
    sp_registrar_via(
        p_nombre           => 'Av. Universidad',
        p_tipo             => 'avenida urbana',
        p_condicionTerreno => 'pavimentada plana',
        p_longitud         => -66.914600,
        p_latitud          => 10.506100,
        p_elevacion        => 900.50,
        p_modo_inicial     => 'autobus',
        p_idV_out          => v_via_plana
    );

    sp_registrar_via(
        p_nombre           => 'Subida Sabas Nieves',
        p_tipo             => 'sendero',
        p_condicionTerreno => 'escalinata empinada',
        p_longitud         => -66.849000,
        p_latitud          => 10.528000,
        p_elevacion        => 1350.00,
        p_modo_inicial     => 'peatonal',
        p_idV_out          => v_via_montana
    );

    sp_registrar_via(
        p_nombre           => 'Calle Secundaria Oeste',
        p_tipo             => 'calle',
        p_condicionTerreno => 'asfalto irregular',
        p_longitud         => -66.920000,
        p_latitud          => 10.501000,
        p_elevacion        => 890.00,
        p_modo_inicial     => 'autobus',
        p_idV_out          => v_via_cerrada
    );
    sp_actualizar_via(v_via_cerrada, 'cierre total por mantenimiento', 'asfalto irregular');

    -- 2. PARADAS DE TRANSPORTE 
    sp_registrar_parada(
        p_codPT             => 'PT-CAP-01',
        p_nombrePT          => 'Estacion Capitolio',
        p_modalidad         => 'metro',
        p_tarifaBasica      => 10.00,
        p_nivelDiscapacidad => 'alta',
        p_longitud          => -66.916000,
        p_latitud           => 10.505500,
        p_elevacion         => 900.00,
        p_frecuencia        => 6,
        p_capacidadAforo    => 300,
        p_apertura          => '05:30',
        p_cierre            => '23:00',
        p_idV               => v_via_plana,
        p_equipamiento      => 'rampa y ascensor'
    );

    sp_registrar_parada(
        p_codPT             => 'PT-ALT-02',
        p_nombrePT          => 'Parada Altamira Norte',
        p_modalidad         => 'autobus',
        p_tarifaBasica      => 15.00,
        p_nivelDiscapacidad => 'baja',
        p_longitud          => -66.850000,
        p_latitud           => 10.520000,
        p_elevacion         => 980.00,
        p_frecuencia        => 20,
        p_capacidadAforo    => 40,
        p_apertura          => '06:00',
        p_cierre            => '20:00',
        p_idV               => v_via_montana,
        p_equipamiento      => 'techo y banca'
    );

    INSERT INTO AllegadaA (codPT, nombreH, nombreP, nombreMH, nombreEH)
    VALUES ('PT-CAP-01', 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');

    -- 3. RUTA FIJA + HITOS + REORDEN + GUIA + TRANSBORDO
    sp_crear_ruta_fija(
        p_nombreR         => 'Circuito Historico Centro',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_duracion        => 90,
        p_mejorHoraInicio => '09:00',
        p_nivelDificultad => 'bajo',
        p_idV             => v_via_plana,
        p_hito1           => 'Plaza Bolivar',
        p_parroquia1      => 'Catedral',
        p_hito2           => 'Panteon Nacional',
        p_parroquia2      => 'Altagracia'
    );

    sp_agregar_hito_ruta(
        'Circuito Historico Centro', 'Libertador', 'Distrito Capital',
        'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital'
    );
    sp_reordenar_hito_ruta('Circuito Historico Centro', 'Libertador', 'Distrito Capital', 2, 3);
    sp_quitar_hito_ruta('Circuito Historico Centro', 'Libertador', 'Distrito Capital', 2);
    sp_agregar_hito_ruta(
        'Circuito Historico Centro', 'Libertador', 'Distrito Capital',
        'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital'
    );

    sp_asignar_guia_ruta('LIC-001', 'REG-001', 'Circuito Historico Centro', 'Libertador', 'Distrito Capital');

    INSERT INTO EsTransbordoDe (codPT, nombreR, nombreM, nombreE)
    VALUES ('PT-CAP-01', 'Circuito Historico Centro', 'Libertador', 'Distrito Capital');

    -- 4. RUTA DINAMICA 
    sp_crear_ruta_dinamica(
        p_nombreR         => 'Ascenso Express Avila',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_docIdentidadVis => 'V-20111222',
        p_duracion        => 150,
        p_mejorHoraInicio => '07:00',
        p_nivelDificultad => 'alto',
        p_prefTransporte  => 'caminata',
        p_idV             => v_via_montana,
        p_hito1           => 'Teatro Teresa Carreno',
        p_parroquia1      => 'San Agustin',
        p_hito2           => 'Teleferico Warairarepano',
        p_parroquia2      => 'San Bernardino'
    );

    -- Ruta dinamica temporal para probar eliminacion sin recorridos
    sp_crear_ruta_dinamica(
        p_nombreR         => 'Ruta Temporal Borrable',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_docIdentidadVis => 'V-20111222',
        p_duracion        => 45,
        p_mejorHoraInicio => '10:00',
        p_nivelDificultad => 'bajo',
        p_prefTransporte  => 'metro',
        p_idV             => v_via_plana,
        p_hito1           => 'Plaza Bolivar',
        p_parroquia1      => 'Catedral',
        p_hito2           => 'Panteon Nacional',
        p_parroquia2      => 'Altagracia'
    );
    sp_eliminar_ruta_dinamica('Ruta Temporal Borrable', 'Libertador', 'Distrito Capital');

    -- 5. INCIDENCIAS
    -- Reportada por Visitante -> preliminar -> verificada -> prorrogada -> cerrada
    sp_reportar_incidencia(
        p_descripcion             => 'Bache en canal derecho frente a la plaza',
        p_fechaEstimadaResolucion => SYSDATE + 3,
        p_nivelSeveridad          => 'medio',
        p_idUsuario               => 1,
        p_idV                     => v_via_plana,
        p_numReporte_out          => v_inc_vis
    );
    sp_verificar_incidencia(v_inc_vis, 'G-20000001-1', 'medio');
    sp_prorrogar_incidencia(v_inc_vis, SYSDATE + 7, 'Espera de asfalto por lluvias');
    sp_cerrar_incidencia(v_inc_vis, 'G-20000001-1');

    -- Reportada por Institucion sobre Hito -> nace 'activo'
    sp_reportar_incidencia(
        p_descripcion             => 'Mantenimiento preventivo de guayas del teleferico',
        p_fechaEstimadaResolucion => SYSDATE + 5,
        p_nivelSeveridad          => 'critico',
        p_idUsuario               => 3,
        p_nombreH                 => 'Teleferico Warairarepano',
        p_nombreP                 => 'San Bernardino',
        p_nombreMH                => 'Libertador',
        p_nombreEH                => 'Distrito Capital',
        p_numReporte_out          => v_inc_inst
    );

    -- 6. RECORRIDO
    sp_iniciar_recorrido(
        p_nombreR         => 'Circuito Historico Centro',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_docIdentidadVis => 'V-20111222',
        p_idR_out         => v_rec_1
    );
    sp_completar_recorrido(v_rec_1);

    COMMIT;
END;
/

-- PARTE C: VERIFICACION DE LAS 5 FUNCIONES
SELECT nombreR,
       duracion,
       nivelDificultad,
       fn_ruta_operativa(nombreR, nombreM, nombreE)                            AS operativa,
       fn_contar_incidencias_ruta(nombreR, nombreM, nombreE)                   AS incidencias,
       fn_ruta_accesible(nombreR, nombreM, nombreE)                            AS accesible,
       fn_puntuacion_recomendacion(nombreR, nombreM, nombreE, 180, 'N', 'bajo') AS score_180,
       fn_puntuacion_recomendacion(nombreR, nombreM, nombreE, 120, 'S', 'bajo') AS score_120_acc
FROM Ruta;

SELECT codPT,
       modalidad,
       frecuencia,
       fn_tiempo_llegada_parada(codPT, 2.5) AS min_estimados_2_5km
FROM ParadaTransporte;