-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 5: Carga inicial de datos de prueba (M1) - Version pulida
-- =====================================================================

-- Limpieza previa de datos de M1
ALTER TRIGGER trg_parroquia_min_municipio DISABLE;
ALTER TRIGGER trg_municipio_min_estado DISABLE;

-- Limpieza defensiva de referencias de M2 hacia Hito/territorio de M1.
-- Si M2 ya tiene datos, evita:
--   ORA-20104 por trg_hito_politica_borrado (hito asociado a una ruta)
--   ORA-02292 por FKs sin ON DELETE CASCADE (SeConformaPor, AllegadaA,
--   Incidencia y Ruta -> Municipio)
-- Se tolera ORA-00942 para poder correr este script antes de crear M2/M3.
DECLARE
    TYPE t_sentencias IS TABLE OF VARCHAR2(4000);
    v_sentencias t_sentencias := t_sentencias(
        'DELETE FROM Incidencia WHERE nombreH IS NOT NULL',
        'DELETE FROM Recorrido',
        'DELETE FROM Ruta',
        'DELETE FROM AllegadaA',
        'DELETE FROM SeConformaPor'
    );
BEGIN
    FOR i IN v_sentencias.FIRST .. v_sentencias.LAST LOOP
        BEGIN
            EXECUTE IMMEDIATE v_sentencias(i);
        EXCEPTION
            WHEN OTHERS THEN
            IF SQLCODE != -942 THEN RAISE; END IF;  -- ORA-00942: tabla no existe
        END;
    END LOOP;
END;
/

DELETE FROM Hito;
DELETE FROM Categoria;
DELETE FROM Parroquia;
DELETE FROM Municipio;
DELETE FROM Estado;

ALTER TRIGGER trg_parroquia_min_municipio ENABLE;
ALTER TRIGGER trg_municipio_min_estado ENABLE;

-- 1. ESTADOS
INSERT INTO Estado (nombreE) 
    VALUES ('Distrito Capital');
INSERT INTO Estado (nombreE) 
    VALUES ('Miranda');
INSERT INTO Estado (nombreE) 
    VALUES ('Merida');
INSERT INTO Estado (nombreE) 
    VALUES ('Nueva Esparta');
INSERT INTO Estado (nombreE) 
    VALUES ('Bolivar');
INSERT INTO Estado (nombreE) 
    VALUES ('Falcon');
INSERT INTO Estado (nombreE) 
    VALUES ('Zulia');

-- 2. MUNICIPIOS (Incluye homonimos Libertador y Sucre en distintos estados)
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Libertador', 'Distrito Capital');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Chacao', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Sucre', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('El Hatillo', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Libertador', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Santos Marquina', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Arismendi', 'Nueva Esparta');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Maneiro', 'Nueva Esparta');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Angostura del Orinoco', 'Bolivar');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Gran Sabana', 'Bolivar');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Miranda', 'Falcon');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Sucre', 'Zulia');

-- 3. PARROQUIAS (Incluye homonimas San Jose y Catedral en distintos estados)
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Chacao', 'Chacao', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Petare', 'Sucre', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Rosalia de Palermo', 'El Hatillo', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Sagrario', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Mucuruba', 'Santos Marquina', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('La Asuncion', 'Arismendi', 'Nueva Esparta');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Angostura del Orinoco', 'Bolivar');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Elena de Uairen', 'Gran Sabana', 'Bolivar');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Ana', 'Miranda', 'Falcon');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Jose', 'Sucre', 'Zulia');

-- 4. CATEGORIAS
INSERT INTO Categoria (nombreC) 
    VALUES ('Monumento Historico');
INSERT INTO Categoria (nombreC) 
    VALUES ('Museo y Arte');
INSERT INTO Categoria (nombreC) 
    VALUES ('Plaza y Espacio Urbano');
INSERT INTO Categoria (nombreC) 
    VALUES ('Patrimonio Natural');
INSERT INTO Categoria (nombreC) 
    VALUES ('Arquitectura Colonial');
INSERT INTO Categoria (nombreC) 
    VALUES ('Mirador Panoramico');
INSERT INTO Categoria (nombreC) 
    VALUES ('Gastronomia y Mercado');

-- 5. HITOS
-- Distrito Capital
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.506064, -66.914639, 922.00);
INSERT INTO Hito 
    VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.511944, -66.912222, 945.00);
INSERT INTO Hito 
    VALUES ('Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.504722, -66.913056, 920.00);
INSERT INTO Hito 
    VALUES ('Teatro Municipal de Caracas', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'en restauracion', 'N', 10.501667, -66.917500, 912.00);
INSERT INTO Hito 
    VALUES ('Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.500833, -66.896944, 895.00);

-- Caso especial del enunciado: dos hitos con exactamente la misma latitud/longitud
-- en distintos niveles de una misma edificacion (Centro Financiero Confinanzas / Torre)
INSERT INTO Hito 
    VALUES ('Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.508200, -66.905100, 930.00);
INSERT INTO Hito 
    VALUES ('Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.508200, -66.905100, 1085.00);

-- Caso de hito cerrado permanentemente (para validar regla de anclajes y RF-10)
INSERT INTO Hito 
    VALUES ('Antiguo Mercado de San Jose', 'San Jose', 'Libertador', 'Distrito Capital', 'cerrado permanentemente', 'N', 10.509100, -66.906400, 932.00);

-- Miranda
INSERT INTO Hito 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'disponible', 'N', 10.496389, -66.843056, 865.00);
INSERT INTO Hito 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'disponible', 'S', 10.478333, -66.805833, 845.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'disponible', 'S', 10.423889, -66.825833, 1140.00);

-- Merida
INSERT INTO Hito 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'disponible', 'N', 8.597500, -71.143611, 1630.00);
INSERT INTO Hito 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'clausurado temporalmente', 'N', 8.545833, -71.050278, 4765.00);

-- Nueva Esparta, Bolivar, Falcon y Zulia
INSERT INTO Hito 
    VALUES ('Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta', 'disponible', 'N', 10.996944, -63.796389, 12.00);
INSERT INTO Hito 
    VALUES ('Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta', 'disponible', 'N', 11.036389, -63.865278, 125.00);
INSERT INTO Hito 
    VALUES ('Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar', 'disponible', 'N', 8.144722, -63.549167, 54.00);
INSERT INTO Hito 
    VALUES ('Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar', 'disponible', 'S', 5.424167, -61.216389, 1080.00);
INSERT INTO Hito 
    VALUES ('Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon', 'disponible', 'S', 11.404444, -69.673333, 21.00);
INSERT INTO Hito 
    VALUES ('Muelle Turistico de Bobures', 'San Jose', 'Sucre', 'Zulia', 'disponible', 'S', 9.243056, -71.178333, 4.00);

-- 6. PERTENECE (Todo hito tiene al menos 1 categoria)
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Caracas', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Caracas', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Antiguo Mercado de San Jose', 'San Jose', 'Libertador', 'Distrito Capital', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Muelle Turistico de Bobures', 'San Jose', 'Sucre', 'Zulia', 'Plaza y Espacio Urbano');

-- 7. HORARIOS (Para hitos con libreAcceso = 'N')
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '16:00', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Domingo', '10:00', '16:00', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');

INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '09:30', '15:30', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');

INSERT INTO Horario 
    VALUES ('Martes', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Domingo', '10:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');

INSERT INTO Horario 
    VALUES ('Miercoles', '10:00', '18:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '10:00', '18:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '18:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '19:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');

INSERT INTO Horario 
    VALUES ('Jueves', '14:00', '21:00', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '14:00', '22:00', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '12:00', '22:00', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');

INSERT INTO Horario 
    VALUES ('Martes', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Miercoles', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Jueves', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Viernes', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Sabado', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Domingo', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');

INSERT INTO Horario 
    VALUES ('Lunes', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Miercoles', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Viernes', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Sabado', '08:30', '18:30', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Domingo', '08:30', '18:30', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');

-- 8. PUNTOS DE ANCLAJE DE REALIDAD AUMENTADA
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.25, 0.00, 180.00, 10.506064, -66.914639, 1.50, 5.00, 35.00, 'RA_ESTATUA_BOLIVAR_3D', 'Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.50, 15.00, 90.00, 10.511944, -66.912222, 3.00, 10.00, 40.00, 'RA_FACHADA_PANTEON_1875', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.00, 0.00, 270.00, 10.504722, -66.913056, 1.20, 0.00, 25.00, 'RA_PATIO_COLONIAL_1783', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.80, 0.00, 150.00, 10.508200, -66.905100, 155.00, -10.00, 45.00, 'RA_PANORAMICA_VALLE_CARACAS_3D', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (2.00, 45.00, 120.00, 10.496389, -66.843056, 2.00, 0.00, 50.00, 'RA_NAO_SANTA_MARIA_3D', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.75, 10.00, 45.00, 10.996944, -63.796389, 4.50, -5.00, 60.00, 'RA_CANONES_PAMPATAR_3D', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.40, 0.00, 315.00, 8.144722, -63.549167, 1.80, 0.00, 30.00, 'RA_DISCURSO_ANGOSTURA_3D', 'Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.60, 20.00, 200.00, 11.404444, -69.673333, 2.20, 3.00, 45.00, 'RA_CASCO_COLONIAL_CORO_3D', 'Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon');
COMMIT;