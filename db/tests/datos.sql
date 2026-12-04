-- =====================================================================
-- RutasVenezuela - DATOS DE PRUEBA INTEGRADOS (M1 + M2 + M3)
-- Inserta multiples datos realistas en TODAS las 40 tablas del proyecto
-- e incluye consultas de verificacion al final.
-- =====================================================================

SET SERVEROUTPUT ON;
SET DEFINE OFF;

-- =====================================================================
-- 1. MODULO 1: TERRITORIO, CATEGORIAS, HITOS, HORARIOS, RA Y EVENTOS
-- =====================================================================

-- 1.1. Estado (4)
INSERT INTO Estado (nombreE) VALUES ('Distrito Capital');
INSERT INTO Estado (nombreE) VALUES ('Merida');
INSERT INTO Estado (nombreE) VALUES ('Miranda');
INSERT INTO Estado (nombreE) VALUES ('Nueva Esparta');

-- 1.2. Municipio (6)
INSERT INTO Municipio (nombreM, nombreE) VALUES ('Libertador', 'Distrito Capital');
INSERT INTO Municipio (nombreM, nombreE) VALUES ('Libertador', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) VALUES ('Santos Marquina', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) VALUES ('Sucre', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) VALUES ('Sucre', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) VALUES ('Maneiro', 'Nueva Esparta');

-- 1.3. Parroquia (9)
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('San Bernardino', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Sagrario', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Tabay', 'Santos Marquina', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Lagunillas', 'Sucre', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Petare', 'Sucre', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) VALUES ('Aguirre', 'Maneiro', 'Nueva Esparta');

-- 1.4. Categoria (6)
INSERT INTO Categoria (nombreC) VALUES ('Historico');
INSERT INTO Categoria (nombreC) VALUES ('Cultural');
INSERT INTO Categoria (nombreC) VALUES ('Natural');
INSERT INTO Categoria (nombreC) VALUES ('Religioso');
INSERT INTO Categoria (nombreC) VALUES ('Gastronomico');
INSERT INTO Categoria (nombreC) VALUES ('Mirador');

-- 1.5. Hito (12)
INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.506083, -66.914639, 900.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.511944, -66.912222, 920.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.499167, -66.898889, 895.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital', 'en restauracion', 'N', 10.525000, -66.885000, 1020.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Museo Quinta de Anauco', 'San Bernardino', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.514120, -66.897510, 935.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Antiguo Teatro Colonial', 'Catedral', 'Libertador', 'Distrito Capital', 'cerrado permanentemente', 'N', 10.504200, -66.916500, 902.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida', 'disponible', 'S', 8.598056, -71.143889, 1630.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Estacion Barinitas Mukumbari', 'Sagrario', 'Libertador', 'Merida', 'disponible', 'N', 8.594444, -71.140833, 1577.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Sector La Mucuy Sierra Nevada', 'Tabay', 'Santos Marquina', 'Merida', 'clausurado temporalmente', 'N', 8.628611, -71.036944, 2150.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'disponible', 'S', 10.478333, -66.809167, 860.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta', 'disponible', 'N', 10.996944, -63.797222, 12.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Faro de Punta Ballena', 'Aguirre', 'Maneiro', 'Nueva Esparta', 'disponible', 'S', 10.995800, -63.776400, 28.00);

-- 1.6. Pertenece (19)
INSERT INTO Pertenece VALUES ('Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital', 'Historico');
INSERT INTO Pertenece VALUES ('Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital', 'Cultural');
INSERT INTO Pertenece VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'Historico');
INSERT INTO Pertenece VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'Cultural');
INSERT INTO Pertenece VALUES ('Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital', 'Cultural');
INSERT INTO Pertenece VALUES ('Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital', 'Natural');
INSERT INTO Pertenece VALUES ('Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital', 'Mirador');
INSERT INTO Pertenece VALUES ('Museo Quinta de Anauco', 'San Bernardino', 'Libertador', 'Distrito Capital', 'Historico');
INSERT INTO Pertenece VALUES ('Museo Quinta de Anauco', 'San Bernardino', 'Libertador', 'Distrito Capital', 'Cultural');
INSERT INTO Pertenece VALUES ('Antiguo Teatro Colonial', 'Catedral', 'Libertador', 'Distrito Capital', 'Historico');
INSERT INTO Pertenece VALUES ('Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida', 'Religioso');
INSERT INTO Pertenece VALUES ('Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida', 'Historico');
INSERT INTO Pertenece VALUES ('Estacion Barinitas Mukumbari', 'Sagrario', 'Libertador', 'Merida', 'Mirador');
INSERT INTO Pertenece VALUES ('Sector La Mucuy Sierra Nevada', 'Tabay', 'Santos Marquina', 'Merida', 'Natural');
INSERT INTO Pertenece VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'Historico');
INSERT INTO Pertenece VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'Gastronomico');
INSERT INTO Pertenece VALUES ('Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta', 'Historico');
INSERT INTO Pertenece VALUES ('Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta', 'Mirador');
INSERT INTO Pertenece VALUES ('Faro de Punta Ballena', 'Aguirre', 'Maneiro', 'Nueva Esparta', 'Mirador');

-- 1.7. Horario (8 secciones x cada hito sin libre acceso - 25)
INSERT INTO Horario VALUES ('Martes',    '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Miercoles', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Jueves',    '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Viernes',   '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Sabado',    '09:00', '16:00', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Domingo',   '10:00', '15:00', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');

INSERT INTO Horario VALUES ('Miercoles', '10:00', '20:00', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Jueves',    '10:00', '20:00', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Viernes',   '10:00', '21:00', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Sabado',    '10:00', '21:00', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Domingo',   '11:00', '19:00', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');

INSERT INTO Horario VALUES ('Jueves',    '09:00', '18:00', 'Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Viernes',   '09:00', '18:00', 'Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Sabado',    '08:30', '19:00', 'Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Domingo',   '08:30', '19:00', 'Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital');

INSERT INTO Horario VALUES ('Martes',    '09:00', '16:00', 'Museo Quinta de Anauco', 'San Bernardino', 'Libertador', 'Distrito Capital');
INSERT INTO Horario VALUES ('Sabado',    '09:30', '16:00', 'Museo Quinta de Anauco', 'San Bernardino', 'Libertador', 'Distrito Capital');

INSERT INTO Horario VALUES ('Lunes',     '08:00', '14:00', 'Antiguo Teatro Colonial', 'Catedral', 'Libertador', 'Distrito Capital');

INSERT INTO Horario VALUES ('Miercoles', '08:00', '16:00', 'Estacion Barinitas Mukumbari', 'Sagrario', 'Libertador', 'Merida');
INSERT INTO Horario VALUES ('Sabado',    '08:00', '17:00', 'Estacion Barinitas Mukumbari', 'Sagrario', 'Libertador', 'Merida');
INSERT INTO Horario VALUES ('Domingo',   '08:00', '17:00', 'Estacion Barinitas Mukumbari', 'Sagrario', 'Libertador', 'Merida');

INSERT INTO Horario VALUES ('Sabado',    '07:00', '15:00', 'Sector La Mucuy Sierra Nevada', 'Tabay', 'Santos Marquina', 'Merida');
INSERT INTO Horario VALUES ('Domingo',   '07:00', '15:00', 'Sector La Mucuy Sierra Nevada', 'Tabay', 'Santos Marquina', 'Merida');

INSERT INTO Horario VALUES ('Lunes',     '09:00', '17:30', 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario VALUES ('Sabado',    '09:00', '18:00', 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');

-- 1.8. PuntoAnclaje (6)
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
VALUES (1.50, 0.00, 90.00, 10.506100, -66.914650, 1.80, 0.00, 45.00, 'OBJ-PLZ-ESTATUA-01', 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');

INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
VALUES (1.20, 15.00, 180.00, 10.506050, -66.914600, 2.50, -5.00, 30.00, 'OBJ-PLZ-PLACA-02', 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');

INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
VALUES (2.00, -10.00, 45.00, 10.511960, -66.912200, 4.00, 10.00, 60.00, 'OBJ-PNT-FACHADA-01', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');

INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
VALUES (1.75, 0.00, 270.00, 10.499200, -66.898900, 3.20, 5.00, 50.00, 'OBJ-TTC-SALA-01', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');

INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
VALUES (2.50, 30.00, 120.00, 8.598080, -71.143850, 5.00, 0.00, 55.00, 'OBJ-CAT-MERIDA-01', 'Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida');

INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
VALUES (3.00, -25.00, 315.00, 10.996950, -63.797200, 6.50, -3.00, 80.00, 'OBJ-CAS-PAMPATAR-01', 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');

-- 1.9. Evento (3) y esSedeDe (5)
DECLARE
    v_ev1 NUMBER;
    v_ev2 NUMBER;
    v_ev3 NUMBER;
BEGIN
    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival Cultural de Caracas', 'Recorridos guiados, conciertos y activacion RA en el centro.', DATE '2026-12-01', DATE '2026-12-15')
    RETURNING idE INTO v_ev1;

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Noche de Patrimonio en el Panteon', 'Iluminacion historica y proyeccion 3D.', DATE '2026-12-18', DATE '2026-12-20')
    RETURNING idE INTO v_ev2;

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Encuentro Patrimonial Insular', 'Feria cultural y visitas guiadas al Castillo de Pampatar.', DATE '2027-01-10', DATE '2027-01-14')
    RETURNING idE INTO v_ev3;

    INSERT INTO esSedeDe VALUES (v_ev1, 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe VALUES (v_ev1, 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe VALUES (v_ev2, 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe VALUES (v_ev3, 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');
    INSERT INTO esSedeDe VALUES (v_ev3, 'Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda');
END;
/

COMMIT;

-- =====================================================================
-- 2. MODULO 3 (ACTORES): USUARIO, VISITANTE, GUIA, COMERCIO, INSTITUCION
-- =====================================================================

BEGIN
    -- 2.1. Visitantes (4) + eAccesibilidad (4)
    registrar_visitante('V-28111222', 'Camila', 'Mendoza', '0414-5551122', 'O+', 'Venezuela', 'Espanol', 'PassVis#01');
    agregar_accesibilidad('V-28111222', 'Ninguna');

    registrar_visitante('V-30222333', 'Andres', 'Rivas', '0412-5553344', 'A+', 'Venezuela', 'Espanol', 'PassVis#02');
    agregar_accesibilidad('V-30222333', 'Movilidad reducida - silla de ruedas');
    agregar_accesibilidad('V-30222333', 'Requiere rampa de acceso');

    registrar_visitante('P-99887766', 'Sophie', 'Laurent', '0424-5557788', 'B-', 'Francia', 'Frances', 'PassVis#03');
    agregar_accesibilidad('P-99887766', 'Audio guia en frances');

    registrar_visitante('V-25999000', 'Luis', 'Quintero', '0416-5559900', 'O-', 'Venezuela', 'Espanol', 'PassVis#04');

    -- 2.2. Guias (3) + especialidades (5) + idiomas (6)
    registrar_guia('LIC-101', 'RTN-1001', 'MINTUR Nivel A', 8, 25.00, 'Distrito Capital', 'PassGuia#01');
    agregar_especialidad('LIC-101', 'RTN-1001', 'Historia Republicana');
    agregar_especialidad('LIC-101', 'RTN-1001', 'Arquitectura Colonial');
    agregar_idioma('LIC-101', 'RTN-1001', 'Espanol');
    agregar_idioma('LIC-101', 'RTN-1001', 'Ingles');

    registrar_guia('LIC-102', 'RTN-1002', 'MINTUR Montana', 12, 35.00, 'Merida', 'PassGuia#02');
    agregar_especialidad('LIC-102', 'RTN-1002', 'Ecoturismo Andino');
    agregar_especialidad('LIC-102', 'RTN-1002', 'Senderismo de Altura');
    agregar_idioma('LIC-102', 'RTN-1002', 'Espanol');
    agregar_idioma('LIC-102', 'RTN-1002', 'Frances');

    registrar_guia('LIC-103', 'RTN-1003', 'MINTUR Insular', 5, 20.00, 'Nueva Esparta', 'PassGuia#03');
    agregar_especialidad('LIC-103', 'RTN-1003', 'Patrimonio Costero');
    agregar_idioma('LIC-103', 'RTN-1003', 'Espanol');
    agregar_idioma('LIC-103', 'RTN-1003', 'Portugues');

    -- 2.3. Comercios (3)
    registrar_comercio('J-30123456-7', 'Cafe Patrimonial El Centro C.A.', 'Cafeteria', '08:00-19:00', 45, 'PS-DC-8821', '0102-0111-22-0000123456', 'PassCom#01');
    registrar_comercio('J-40987654-3', 'Posada Sierra Nevada S.R.L.', 'Hospedaje y Gastronomia', '07:00-22:00', 80, 'PS-MR-4410', '0105-0222-33-0000654321', 'PassCom#02');
    registrar_comercio('J-50112233-9', 'Bistro Castillo Pampatar C.A.', 'Restaurante', '11:00-23:00', 60, 'PS-NE-1190', '0134-0333-44-0000998877', 'PassCom#03');

    -- 2.4. Instituciones (2)
    registrar_institucion('G-20000111-1', 'Instituto del Patrimonio Cultural', 'Nacional', 'DEC-IPC-1993', 'PassInst#01', 'Carlos Duarte');
    registrar_institucion('G-20000222-2', 'Corporacion Merida Turismo', 'Estadal', 'DEC-CMT-2005', 'PassInst#02', 'Elena Briceno');

    COMMIT;
END;
/

-- =====================================================================
-- 3. MODULO 2: VIAS, PARADAS, RUTAS, RECORRIDOS E INCIDENCIAS
--    + MODULO 3 (OPERACIONES): EXPERIENCIAS, CREDENCIALES, PASAPOR, EVALUACIONES
-- =====================================================================

DECLARE
    v_via_univ      NUMBER;
    v_via_proceres  NUMBER;
    v_via_sabas     NUMBER;
    v_via_merida    NUMBER;
    v_via_mucuy     NUMBER;
    v_via_pampatar  NUMBER;

    v_id_vis1       NUMBER;
    v_id_vis2       NUMBER;
    v_id_guia1      NUMBER;
    v_id_inst1      NUMBER;
    v_id_inst2      NUMBER;

    v_inc_prelim    NUMBER;
    v_inc_guia      NUMBER;
    v_inc_inst_hito NUMBER;
    v_inc_resuelta  NUMBER;

    v_rec_1         NUMBER;
    v_rec_2         NUMBER;
    v_rec_3         NUMBER;
    v_rec_4         NUMBER;

    v_res_1         NUMBER;
    v_res_2         NUMBER;
    v_res_3         NUMBER;
BEGIN
    -- Recuperamos los idUsuario generados por IDENTITY para Visitantes, Guias e Instituciones
    SELECT idUsuario INTO v_id_vis1  FROM Visitante   WHERE docIdentidad = 'V-28111222';
    SELECT idUsuario INTO v_id_vis2  FROM Visitante   WHERE docIdentidad = 'V-30222333';
    SELECT idUsuario INTO v_id_guia1 FROM Guia        WHERE codLicencia  = 'LIC-101' AND nroRegistro = 'RTN-1001';
    SELECT idUsuario INTO v_id_inst1 FROM Institucion WHERE rifI         = 'G-20000111-1';
    SELECT idUsuario INTO v_id_inst2 FROM Institucion WHERE rifI         = 'G-20000222-2';

    -- -----------------------------------------------------------------
    -- 3.1. VIA (6) + MODOS (12)
    -- -----------------------------------------------------------------
    sp_registrar_via('Av. Universidad', 'avenida urbana', 'pavimentada plana', -66.914600, 10.506100, 900.50, 'autobus', v_via_univ);
    INSERT INTO Modos (idV, valor) VALUES (v_via_univ, 'peatonal');

    sp_registrar_via('Paseo Los Proceres', 'bulevar', 'pavimentado accesible', -66.899000, 10.489000, 895.00, 'peatonal', v_via_proceres);
    INSERT INTO Modos (idV, valor) VALUES (v_via_proceres, 'bicicleta');

    sp_registrar_via('Subida Sabas Nieves', 'sendero', 'escalinata empinada', -66.849000, 10.528000, 1350.00, 'peatonal', v_via_sabas);

    sp_registrar_via('Av. Bolivar de Merida', 'avenida urbana', 'pavimentada plana', -71.144000, 8.598000, 1625.00, 'autobus', v_via_merida);
    INSERT INTO Modos (idV, valor) VALUES (v_via_merida, 'taxi');
    INSERT INTO Modos (idV, valor) VALUES (v_via_merida, 'peatonal');
    sp_actualizar_via(v_via_merida, 'cierre parcial', 'pavimentada plana');

    sp_registrar_via('Carretera La Mucuy', 'carretera rural', 'asfalto irregular', -71.037000, 8.628000, 2100.00, 'vehiculo 4x4', v_via_mucuy);
    sp_actualizar_via(v_via_mucuy, 'cierre total por mantenimiento', 'asfalto irregular');

    sp_registrar_via('Av. Aldonza Manrique', 'avenida costera', 'pavimentada plana', -63.797500, 10.996800, 10.00, 'autobus', v_via_pampatar);
    INSERT INTO Modos (idV, valor) VALUES (v_via_pampatar, 'bicicleta');
    INSERT INTO Modos (idV, valor) VALUES (v_via_pampatar, 'peatonal');

    -- -----------------------------------------------------------------
    -- 3.2. PARADATRANSPORTE (6) + EQUIPAMIENTO (10) + LOCALIZADAEN (7) + ALLEGADAA (7)
    -- -----------------------------------------------------------------
    sp_registrar_parada('PT-CCS-01', 'Estacion Capitolio', 'metro', 10.00, 'alta', -66.916000, 10.505500, 900.00, 5, 350, '05:30', '23:00', v_via_univ, 'rampa y ascensor');
    INSERT INTO Equipamiento VALUES ('PT-CCS-01', 'senaletica braille');

    sp_registrar_parada('PT-CCS-02', 'Estacion Bellas Artes', 'metro', 10.00, 'alta', -66.899500, 10.499500, 895.00, 6, 300, '05:30', '23:00', v_via_univ, 'ascensor');
    INSERT INTO Equipamiento VALUES ('PT-CCS-02', 'iluminacion LED');
    INSERT INTO LocalizadaEn VALUES ('PT-CCS-02', v_via_proceres);

    sp_registrar_parada('PT-CCS-03', 'Parada Altamira Norte', 'autobus', 15.00, 'baja', -66.850000, 10.520000, 980.00, 20, 40, '06:00', '20:00', v_via_sabas, 'techo y banca');
    sp_actualizar_parada('PT-CCS-03', 'en mantenimiento', 15.00, 20, '06:00', '20:00');

    sp_registrar_parada('PT-MRD-01', 'Terminal Trolebus Centro', 'trolebus', 12.00, 'media', -71.145000, 8.597500, 1620.00, 10, 180, '06:00', '21:30', v_via_merida, 'rampa de acceso');
    INSERT INTO Equipamiento VALUES ('PT-MRD-01', 'pantalla informativa');

    sp_registrar_parada('PT-MRD-02', 'Parada Rural La Mucuy', 'rustico 4x4', 40.00, 'ninguna', -71.038000, 8.627000, 2080.00, 45, 16, '06:30', '16:30', v_via_mucuy, 'parada techada');
    sp_actualizar_parada('PT-MRD-02', 'fuera de servicio', 40.00, 45, '06:30', '16:30');

    sp_registrar_parada('PT-NVE-01', 'Parada Castillo Pampatar', 'autobus', 18.00, 'alta', -63.798000, 10.996500, 11.00, 12, 60, '06:00', '22:00', v_via_pampatar, 'rampa');
    INSERT INTO Equipamiento VALUES ('PT-NVE-01', 'techo y banca');

    INSERT INTO AllegadaA VALUES ('PT-CCS-01', 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');
    INSERT INTO AllegadaA VALUES ('PT-CCS-01', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
    INSERT INTO AllegadaA VALUES ('PT-CCS-02', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
    INSERT INTO AllegadaA VALUES ('PT-CCS-03', 'Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital');
    INSERT INTO AllegadaA VALUES ('PT-MRD-01', 'Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida');
    INSERT INTO AllegadaA VALUES ('PT-MRD-02', 'Sector La Mucuy Sierra Nevada', 'Tabay', 'Santos Marquina', 'Merida');
    INSERT INTO AllegadaA VALUES ('PT-NVE-01', 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');

    -- -----------------------------------------------------------------
    -- 3.3. RUTA FIJA (2) + RUTA DINAMICA (2) + PREFTRANSPORTE + SEDESPLEGAEN
    --      + SECONFORMAPOR + ESTRANSBORDODE (4) + ADSCRIBE
    -- -----------------------------------------------------------------
    sp_crear_ruta_fija(
        p_nombreR => 'Circuito Historico Libertador', p_nombreM => 'Libertador', p_nombreE => 'Distrito Capital',
        p_duracion => 110, p_mejorHoraInicio => '09:00', p_nivelDificultad => 'bajo',
        p_idV => v_via_univ,
        p_hito1 => 'Plaza Bolivar', p_parroquia1 => 'Catedral',
        p_hito2 => 'Panteon Nacional', p_parroquia2 => 'Altagracia'
    );
    INSERT INTO SeDesplegaEn VALUES ('Circuito Historico Libertador', 'Libertador', 'Distrito Capital', v_via_proceres);
    sp_agregar_hito_ruta(
        'Circuito Historico Libertador', 'Libertador', 'Distrito Capital',
        'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital'
    );
    INSERT INTO EsTransbordoDe VALUES ('PT-CCS-01', 'Circuito Historico Libertador', 'Libertador', 'Distrito Capital');
    INSERT INTO EsTransbordoDe VALUES ('PT-CCS-02', 'Circuito Historico Libertador', 'Libertador', 'Distrito Capital');
    sp_asignar_guia_ruta('LIC-101', 'RTN-1001', 'Circuito Historico Libertador', 'Libertador', 'Distrito Capital');

    sp_crear_ruta_fija(
        p_nombreR => 'Travesia Andina Merida', p_nombreM => 'Libertador', p_nombreE => 'Merida',
        p_duracion => 180, p_mejorHoraInicio => '08:00', p_nivelDificultad => 'medio',
        p_idV => v_via_merida,
        p_hito1 => 'Catedral Basilica de Merida', p_parroquia1 => 'Sagrario',
        p_hito2 => 'Estacion Barinitas Mukumbari', p_parroquia2 => 'Sagrario'
    );
    sp_agregar_hito_ruta(
        'Travesia Andina Merida', 'Libertador', 'Merida',
        'Sector La Mucuy Sierra Nevada', 'Tabay', 'Santos Marquina', 'Merida'
    );
    INSERT INTO EsTransbordoDe VALUES ('PT-MRD-01', 'Travesia Andina Merida', 'Libertador', 'Merida');
    sp_asignar_guia_ruta('LIC-102', 'RTN-1002', 'Travesia Andina Merida', 'Libertador', 'Merida');

    sp_crear_ruta_dinamica(
        p_nombreR => 'Aventura Warairarepano', p_nombreM => 'Libertador', p_nombreE => 'Distrito Capital',
        p_docIdentidadVis => 'V-28111222',
        p_duracion => 150, p_mejorHoraInicio => '07:00', p_nivelDificultad => 'alto',
        p_prefTransporte => 'caminata', p_idV => v_via_sabas,
        p_hito1 => 'Teatro Teresa Carreno', p_parroquia1 => 'San Agustin',
        p_hito2 => 'Teleferico Warairarepano', p_parroquia2 => 'San Bernardino'
    );
    INSERT INTO PrefTransporte VALUES ('Aventura Warairarepano', 'Libertador', 'Distrito Capital', 'teleferico');

    sp_crear_ruta_dinamica(
        p_nombreR => 'Paseo Costero Pampatar', p_nombreM => 'Maneiro', p_nombreE => 'Nueva Esparta',
        p_docIdentidadVis => 'P-99887766',
        p_duracion => 75, p_mejorHoraInicio => '16:30', p_nivelDificultad => 'bajo',
        p_prefTransporte => 'bicicleta', p_idV => v_via_pampatar,
        p_hito1 => 'Castillo San Carlos de Borromeo', p_parroquia1 => 'Aguirre',
        p_hito2 => 'Faro de Punta Ballena', p_parroquia2 => 'Aguirre'
    );
    INSERT INTO PrefTransporte VALUES ('Paseo Costero Pampatar', 'Maneiro', 'Nueva Esparta', 'peatonal');
    INSERT INTO EsTransbordoDe VALUES ('PT-NVE-01', 'Paseo Costero Pampatar', 'Maneiro', 'Nueva Esparta');
    sp_asignar_guia_ruta('LIC-103', 'RTN-1003', 'Paseo Costero Pampatar', 'Maneiro', 'Nueva Esparta');

    -- -----------------------------------------------------------------
    -- 3.4. RECORRIDO (5)
    -- -----------------------------------------------------------------
    sp_iniciar_recorrido('Circuito Historico Libertador', 'Libertador', 'Distrito Capital', 'V-28111222', v_rec_1);
    sp_completar_recorrido(v_rec_1);

    sp_iniciar_recorrido('Circuito Historico Libertador', 'Libertador', 'Distrito Capital', 'V-30222333', v_rec_2);
    sp_completar_recorrido(v_rec_2);

    sp_iniciar_recorrido('Aventura Warairarepano', 'Libertador', 'Distrito Capital', 'P-99887766', v_rec_3);

    sp_iniciar_recorrido('Paseo Costero Pampatar', 'Maneiro', 'Nueva Esparta', 'P-99887766', v_rec_4);
    sp_completar_recorrido(v_rec_4);

    INSERT INTO Recorrido (fechaInicio, fechaFin, completado, nombreR, nombreM, nombreE, docIdentidadVis)
    VALUES (ADD_MONTHS(TRUNC(SYSDATE), -1), ADD_MONTHS(TRUNC(SYSDATE), -1) + 1, 'S',
            'Travesia Andina Merida', 'Libertador', 'Merida', 'V-28111222');

    -- -----------------------------------------------------------------
    -- 3.5. INCIDENCIA (5)
    -- -----------------------------------------------------------------
    sp_reportar_incidencia(
        p_descripcion => 'Acumulacion de agua en cruce frente a la esquina de San Francisco',
        p_fechaEstimadaResolucion => SYSDATE + 4, p_nivelSeveridad => 'bajo',
        p_idUsuario => v_id_vis1, p_idV => v_via_univ, p_numReporte_out => v_inc_prelim
    );

    sp_reportar_incidencia(
        p_descripcion => 'Deslizamiento menor de tierra en el tramo medio del sendero',
        p_fechaEstimadaResolucion => SYSDATE + 6, p_nivelSeveridad => 'medio',
        p_idUsuario => v_id_guia1, p_idV => v_via_sabas, p_numReporte_out => v_inc_guia
    );
    sp_verificar_incidencia(v_inc_guia, 'G-20000111-1', 'medio');

    sp_reportar_incidencia(
        p_descripcion => 'Mantenimiento mayor de guayas y cabinas del sistema teleferico',
        p_fechaEstimadaResolucion => SYSDATE + 3, p_nivelSeveridad => 'critico',
        p_idUsuario => v_id_inst1,
        p_nombreH => 'Teleferico Warairarepano', p_nombreP => 'San Bernardino',
        p_nombreMH => 'Libertador', p_nombreEH => 'Distrito Capital',
        p_numReporte_out => v_inc_inst_hito
    );
    sp_prorrogar_incidencia(v_inc_inst_hito, SYSDATE + 15, 'Importacion de repuestos de tension');

    sp_reportar_incidencia(
        p_descripcion => 'Alcantarilla sin tapa en Av. Bolivar de Merida',
        p_fechaEstimadaResolucion => SYSDATE + 2, p_nivelSeveridad => 'medio',
        p_idUsuario => v_id_vis2, p_idV => v_via_merida, p_numReporte_out => v_inc_resuelta
    );
    sp_verificar_incidencia(v_inc_resuelta, 'G-20000222-2', 'medio');
    sp_cerrar_incidencia(v_inc_resuelta, 'G-20000222-2');

    INSERT INTO Incidencia (
        descripcion, fechaDeteccion, horaDeteccion, fechaEstimadaResolucion,
        nivelSeveridad, estadoOperativo, fechaVerificacion, rifIVerifica,
        fechaCierre, rifICierra, idUsuario, nombreH, nombreP, nombreMH, nombreEH
    ) VALUES (
        'Reparacion de cubierta del vestibulo principal',
        TRUNC(SYSDATE) - 18, '09:15', TRUNC(SYSDATE) - 10,
        'medio', 'resuelto', TRUNC(SYSDATE) - 17, 'G-20000111-1',
        TRUNC(SYSDATE) - 12, 'G-20000111-1', v_id_inst1,
        'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital'
    );

    -- -----------------------------------------------------------------
    -- 3.6. MODULO 3 (OPERACIONES): EXPERIENCIA (4) + INCLUYE (6) + CANJEA (4)
    -- -----------------------------------------------------------------
    crear_experiencia(
        p_titulo               => 'Tarde de Cafe y Patrimonio en Caracas',
        p_fechaActivacion      => TRUNC(SYSDATE) - 5,
        p_descripcion          => 'Visita guiada por el centro historico con degustacion de cafe.',
        p_fechaVencimiento     => TRUNC(SYSDATE) + 30,
        p_precioTotal          => 45.00,
        p_descuento            => 15.00,
        p_cupoMaxParticipantes => 20,
        p_codPromocional       => 'CCS-PAT-15',
        p_codLicencia          => 'LIC-101',
        p_nroRegistro          => 'RTN-1001',
        p_rifJ                 => 'J-30123456-7',
        p_nombreR              => 'Circuito Historico Libertador',
        p_nombreM              => 'Libertador',
        p_nombreE              => 'Distrito Capital'
    );

    crear_experiencia(
        p_titulo               => 'Ruta Andina y Posada Sierra Nevada',
        p_fechaActivacion      => TRUNC(SYSDATE) - 3,
        p_descripcion          => 'Recorrido andino con almuerzo tipico merideno.',
        p_fechaVencimiento     => TRUNC(SYSDATE) + 45,
        p_precioTotal          => 65.00,
        p_descuento            => 10.00,
        p_cupoMaxParticipantes => 15,
        p_codPromocional       => 'MRD-AND-10',
        p_codLicencia          => 'LIC-102',
        p_nroRegistro          => 'RTN-1002',
        p_rifJ                 => 'J-40987654-3',
        p_nombreR              => 'Travesia Andina Merida',
        p_nombreM              => 'Libertador',
        p_nombreE              => 'Merida'
    );

    crear_experiencia(
        p_titulo               => 'Atardecer Historico en Pampatar',
        p_fechaActivacion      => TRUNC(SYSDATE) - 1,
        p_descripcion          => 'Paseo costero por el Castillo y cena frente al mar.',
        p_fechaVencimiento     => TRUNC(SYSDATE) + 25,
        p_precioTotal          => 55.00,
        p_descuento            => 20.00,
        p_cupoMaxParticipantes => 12,
        p_codPromocional       => 'NVE-MAR-20',
        p_codLicencia          => 'LIC-103',
        p_nroRegistro          => 'RTN-1003',
        p_rifJ                 => 'J-50112233-9',
        p_nombreR              => 'Paseo Costero Pampatar',
        p_nombreM              => 'Maneiro',
        p_nombreE              => 'Nueva Esparta'
    );

    -- Experiencia ya vencida (para probar listar_experiencias_vigentes / retirar_experiencias_vencidas)
    crear_experiencia(
        p_titulo               => 'Edicion Especial Aniversario Caracas',
        p_fechaActivacion      => TRUNC(SYSDATE) - 40,
        p_descripcion          => 'Paquete promocional de temporada pasada.',
        p_fechaVencimiento     => TRUNC(SYSDATE) - 10,
        p_precioTotal          => 30.00,
        p_descuento            => 25.00,
        p_cupoMaxParticipantes => 10,
        p_codPromocional       => 'CCS-OLD-25',
        p_codLicencia          => 'LIC-101',
        p_nroRegistro          => 'RTN-1001',
        p_rifJ                 => 'J-30123456-7',
        p_nombreR              => 'Circuito Historico Libertador',
        p_nombreM              => 'Libertador',
        p_nombreE              => 'Distrito Capital'
    );

    -- incluye (6)
    INSERT INTO incluye VALUES ('Tarde de Cafe y Patrimonio en Caracas', TRUNC(SYSDATE) - 5, 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');
    INSERT INTO incluye VALUES ('Tarde de Cafe y Patrimonio en Caracas', TRUNC(SYSDATE) - 5, 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
    INSERT INTO incluye VALUES ('Ruta Andina y Posada Sierra Nevada', TRUNC(SYSDATE) - 3, 'Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida');
    INSERT INTO incluye VALUES ('Ruta Andina y Posada Sierra Nevada', TRUNC(SYSDATE) - 3, 'Estacion Barinitas Mukumbari', 'Sagrario', 'Libertador', 'Merida');
    INSERT INTO incluye VALUES ('Atardecer Historico en Pampatar', TRUNC(SYSDATE) - 1, 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');
    INSERT INTO incluye VALUES ('Atardecer Historico en Pampatar', TRUNC(SYSDATE) - 1, 'Faro de Punta Ballena', 'Aguirre', 'Maneiro', 'Nueva Esparta');

    -- canjea (4)
    INSERT INTO canjea VALUES ('V-28111222', 'Tarde de Cafe y Patrimonio en Caracas', TRUNC(SYSDATE) - 5);
    INSERT INTO canjea VALUES ('V-30222333', 'Tarde de Cafe y Patrimonio en Caracas', TRUNC(SYSDATE) - 5);
    INSERT INTO canjea VALUES ('V-28111222', 'Ruta Andina y Posada Sierra Nevada', TRUNC(SYSDATE) - 3);
    INSERT INTO canjea VALUES ('P-99887766', 'Atardecer Historico en Pampatar', TRUNC(SYSDATE) - 1);

    -- -----------------------------------------------------------------
    -- 3.7. CREDENCIALACCESO (5)
    -- -----------------------------------------------------------------
    -- 1) Emitida para hito con libreAcceso = 'S' (validada por guia) y luego canjeada hoy
    emitir_credencial(
        p_codCredencial => 'CRED-001', p_fecha => TRUNC(SYSDATE), p_hora => '10:30',
        p_monto => 25.00, p_cantBeneficiarios => 2, p_docIdentidad => 'V-28111222',
        p_codLicencia => 'LIC-101', p_nroRegistro => 'RTN-1001',
        p_nombreH => 'Plaza Bolivar', p_nombreP => 'Catedral',
        p_nombreMH => 'Libertador', p_nombreEH => 'Distrito Capital'
    );
    canjear_credencial('CRED-001');

    -- 2) Canjeada sobre hito con libreAcceso = 'N' en dia/hora valida de su Horario (Martes 11:00)
    INSERT INTO CredencialAcceso (
        codCredencial, fecha, hora, monto, estado, cantBeneficiarios,
        docIdentidad, codLicencia, nroRegistro, rifJ,
        nombreH, nombreP, nombreMH, nombreEH
    ) VALUES (
        'CRED-002', DATE '2026-12-01', '11:00', 15.00, 'canjeado', 1,
        'V-30222333', 'LIC-101', 'RTN-1001', NULL,
        'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital'
    );

    -- 3) Emitida vigente (validada por comercio) sin canjear aun
    emitir_credencial(
        p_codCredencial => 'CRED-003', p_fecha => TRUNC(SYSDATE) + 2, p_hora => '15:00',
        p_monto => 45.00, p_cantBeneficiarios => 3, p_docIdentidad => 'P-99887766',
        p_rifJ => 'J-50112233-9',
        p_nombreH => 'Faro de Punta Ballena', p_nombreP => 'Aguirre',
        p_nombreMH => 'Maneiro', p_nombreEH => 'Nueva Esparta'
    );

    -- 4) Emitida y cancelada (validada por comercio, sin hito especifico)
    emitir_credencial(
        p_codCredencial => 'CRED-004', p_fecha => TRUNC(SYSDATE) + 5, p_hora => '12:00',
        p_monto => 30.00, p_cantBeneficiarios => 2, p_docIdentidad => 'V-25999000',
        p_rifJ => 'J-30123456-7'
    );
    cancelar_credencial('CRED-004');

    -- 5) Vencida (insert directo historico)
    INSERT INTO CredencialAcceso (
        codCredencial, fecha, hora, monto, estado, cantBeneficiarios,
        docIdentidad, codLicencia, nroRegistro, rifJ,
        nombreH, nombreP, nombreMH, nombreEH
    ) VALUES (
        'CRED-005', TRUNC(SYSDATE) - 15, '14:00', 20.00, 'vencido', 1,
        'V-28111222', NULL, NULL, 'J-40987654-3',
        'Catedral Basilica de Merida', 'Sagrario', 'Libertador', 'Merida'
    );

    -- -----------------------------------------------------------------
    -- 3.8. PASAPOR (5) + EVALUACION (4)
    -- -----------------------------------------------------------------
    INSERT INTO pasaPor VALUES ('V-28111222', 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');
    INSERT INTO pasaPor VALUES ('V-28111222', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
    INSERT INTO pasaPor VALUES ('V-30222333', 'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital');
    INSERT INTO pasaPor VALUES ('P-99887766', 'Castillo San Carlos de Borromeo', 'Aguirre', 'Maneiro', 'Nueva Esparta');
    INSERT INTO pasaPor VALUES ('P-99887766', 'Faro de Punta Ballena', 'Aguirre', 'Maneiro', 'Nueva Esparta');

    -- Evaluacion de Ruta (V-28111222 completo 'Circuito Historico Libertador')
    registrar_evaluacion(
        p_calificacion => 5, p_indiceSeguridad => 4,
        p_comentario   => 'Excelente recorrido historico y guia muy preparado.',
        p_docIdentidad => 'V-28111222',
        p_codResena    => v_res_1,
        p_nombreR      => 'Circuito Historico Libertador',
        p_nombreM      => 'Libertador',
        p_nombreE      => 'Distrito Capital'
    );

    -- Evaluacion de Ruta (P-99887766 completo 'Paseo Costero Pampatar')
    registrar_evaluacion(
        p_calificacion => 5, p_indiceSeguridad => 5,
        p_comentario   => 'Muy seguro para caminar al atardecer y hermosa vista.',
        p_docIdentidad => 'P-99887766',
        p_codResena    => v_res_2,
        p_nombreR      => 'Paseo Costero Pampatar',
        p_nombreM      => 'Maneiro',
        p_nombreE      => 'Nueva Esparta'
    );

    -- Evaluacion de Hito (V-28111222 paso por 'Plaza Bolivar')
    registrar_evaluacion(
        p_calificacion => 4, p_indiceSeguridad => 4,
        p_comentario   => 'La reconstruccion 3D en realidad aumentada funciona muy bien.',
        p_docIdentidad => 'V-28111222',
        p_codResena    => v_res_3,
        p_nombreH      => 'Plaza Bolivar',
        p_nombreP      => 'Catedral',
        p_nombreMH     => 'Libertador',
        p_nombreEH     => 'Distrito Capital'
    );

    -- Evaluacion de Hito (V-30222333 paso por 'Teatro Teresa Carreno')
    registrar_evaluacion(
        p_calificacion => 5, p_indiceSeguridad => 5,
        p_comentario   => 'Acceso comodo para silla de ruedas y personal atento.',
        p_docIdentidad => 'V-30222333',
        p_codResena    => v_res_3,
        p_nombreH      => 'Teatro Teresa Carreno',
        p_nombreP      => 'San Agustin',
        p_nombreMH     => 'Libertador',
        p_nombreEH     => 'Distrito Capital'
    );

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Carga completa en las 40 tablas de M1 + M2 + M3 finalizada sin errores.');
END;
/

-- =====================================================================
-- 4. VERIFICACION DE TODAS LAS 40 TABLAS Y PRUEBAS CRUZADAS
-- =====================================================================

-- 4.1. Conteo de filas en TODAS las tablas de M1, M2 y M3
SELECT 'M1  - Estado'            AS tabla, COUNT(*) AS filas FROM Estado UNION ALL
SELECT 'M1  - Municipio',                  COUNT(*) FROM Municipio UNION ALL
SELECT 'M1  - Parroquia',                  COUNT(*) FROM Parroquia UNION ALL
SELECT 'M1  - Categoria',                  COUNT(*) FROM Categoria UNION ALL
SELECT 'M1  - Hito',                       COUNT(*) FROM Hito UNION ALL
SELECT 'M1  - Pertenece',                  COUNT(*) FROM Pertenece UNION ALL
SELECT 'M1  - Horario',                    COUNT(*) FROM Horario UNION ALL
SELECT 'M1  - PuntoAnclaje',               COUNT(*) FROM PuntoAnclaje UNION ALL
SELECT 'M1  - Evento',                     COUNT(*) FROM Evento UNION ALL
SELECT 'M1  - esSedeDe',                   COUNT(*) FROM esSedeDe UNION ALL
SELECT 'M3a - Usuario',                    COUNT(*) FROM Usuario UNION ALL
SELECT 'M3a - Institucion',                COUNT(*) FROM Institucion UNION ALL
SELECT 'M3a - Visitante',                  COUNT(*) FROM Visitante UNION ALL
SELECT 'M3a - eAccesibilidad',             COUNT(*) FROM eAccesibilidad UNION ALL
SELECT 'M3a - Guia',                       COUNT(*) FROM Guia UNION ALL
SELECT 'M3a - especialidades',             COUNT(*) FROM especialidades UNION ALL
SELECT 'M3a - idiomas',                    COUNT(*) FROM idiomas UNION ALL
SELECT 'M3a - Comercio',                   COUNT(*) FROM Comercio UNION ALL
SELECT 'M2  - Via',                        COUNT(*) FROM Via UNION ALL
SELECT 'M2  - Modos',                      COUNT(*) FROM Modos UNION ALL
SELECT 'M2  - ParadaTransporte',           COUNT(*) FROM ParadaTransporte UNION ALL
SELECT 'M2  - Equipamiento',               COUNT(*) FROM Equipamiento UNION ALL
SELECT 'M2  - LocalizadaEn',               COUNT(*) FROM LocalizadaEn UNION ALL
SELECT 'M2  - AllegadaA',                  COUNT(*) FROM AllegadaA UNION ALL
SELECT 'M2  - Ruta',                       COUNT(*) FROM Ruta UNION ALL
SELECT 'M2  - RutaFija',                   COUNT(*) FROM RutaFija UNION ALL
SELECT 'M2  - RutaDinamica',               COUNT(*) FROM RutaDinamica UNION ALL
SELECT 'M2  - PrefTransporte',             COUNT(*) FROM PrefTransporte UNION ALL
SELECT 'M2  - SeConformaPor',              COUNT(*) FROM SeConformaPor UNION ALL
SELECT 'M2  - SeDesplegaEn',               COUNT(*) FROM SeDesplegaEn UNION ALL
SELECT 'M2  - EsTransbordoDe',             COUNT(*) FROM EsTransbordoDe UNION ALL
SELECT 'M2  - Adscribe',                   COUNT(*) FROM Adscribe UNION ALL
SELECT 'M2  - Recorrido',                  COUNT(*) FROM Recorrido UNION ALL
SELECT 'M2  - Incidencia',                 COUNT(*) FROM Incidencia UNION ALL
SELECT 'M3b - Experiencia',                COUNT(*) FROM Experiencia UNION ALL
SELECT 'M3b - incluye',                    COUNT(*) FROM incluye UNION ALL
SELECT 'M3b - canjea',                     COUNT(*) FROM canjea UNION ALL
SELECT 'M3b - CredencialAcceso',           COUNT(*) FROM CredencialAcceso UNION ALL
SELECT 'M3b - pasaPor',                    COUNT(*) FROM pasaPor UNION ALL
SELECT 'M3b - Evaluacion',                 COUNT(*) FROM Evaluacion;

-- 4.2. Prueba de funciones de M1
SELECT nombreH, nombreE, estadoOperativo, libreAcceso,
       fn_hito_disponible_hoy(nombreH, nombreP, nombreM, nombreE) AS disponible_hoy,
       fn_distancia_3d(10.506083, -66.914639, 900, latitud, longitud, elevacion) AS dist_desde_plaza_m
FROM Hito
ORDER BY dist_desde_plaza_m;

-- 4.3. Prueba de funciones de M2
SELECT nombreR, nombreM, nombreE, duracion, nivelDificultad,
       fn_ruta_operativa(nombreR, nombreM, nombreE)                            AS operativa,
       fn_contar_incidencias_ruta(nombreR, nombreM, nombreE)                   AS incidencias,
       fn_ruta_accesible(nombreR, nombreM, nombreE)                            AS accesible,
       fn_puntuacion_recomendacion(nombreR, nombreM, nombreE, 180, 'N', 'bajo') AS score_180,
       fn_puntuacion_recomendacion(nombreR, nombreM, nombreE, 120, 'S', 'bajo') AS score_120_acc
FROM Ruta;

SELECT codPT, nombrePT, modalidad, estadoOperativo,
       fn_tiempo_llegada_parada(codPT, 2.5) AS min_estimados_2_5km
FROM ParadaTransporte;

-- 4.5. Resumen rapido de M3 (Experiencias, Credenciales y Evaluaciones)
SELECT titulo, precioTotal, descuento,
       ROUND(precioTotal * (1 - descuento / 100), 2) AS precio_final,
       cupoMaxParticipantes,
       CASE WHEN SYSDATE BETWEEN fechaActivacion AND fechaVencimiento THEN 'VIGENTE' ELSE 'VENCIDA' END AS vigencia
FROM Experiencia;

SELECT codCredencial, estado, docIdentidad,
       COALESCE(codLicencia, rifJ) AS validador,
       COALESCE(nombreH, 'Servicio General') AS hito_asociado
FROM CredencialAcceso
ORDER BY codCredencial;

SELECT codResena, docIdentidad, calificacion, indiceSeguridad,
       COALESCE(nombreR, nombreH) AS objeto_evaluado,
       CASE WHEN nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS tipo
FROM Evaluacion
ORDER BY codResena;
