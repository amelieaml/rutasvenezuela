-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 5: Carga inicial de datos de prueba (M1) - Version ampliada
-- =====================================================================

-- Limpieza previa de datos de M1
ALTER TRIGGER trg_parroquia_min_municipio DISABLE;
ALTER TRIGGER trg_municipio_min_estado DISABLE;
ALTER TRIGGER trg_essede_min_hito DISABLE;

-- Limpieza defensiva de referencias de M2 hacia Hito/territorio de M1.
-- Se borran primero las tablas hijas para no depender del orden de cascada:
--   - Recorrido -> Ruta no tiene ON DELETE CASCADE.
--   - AllegadaA -> Hito no tiene ON DELETE CASCADE.
--   - Incidencia -> Hito no tiene ON DELETE CASCADE (solo filas con hito).
-- Se tolera ORA-00942 para poder correr este script antes de crear M2/M3.
--
-- Horario, Pertenece y PuntoAnclaje no se borran aqui: caen por ON DELETE
-- CASCADE al borrar Hito. Pertenece no debe borrarse antes de Hito porque
-- trg_pertenece_min_categoria exige que todo hito conserve una categoria.
DECLARE
    TYPE t_sentencias IS TABLE OF VARCHAR2(4000);
    v_sentencias t_sentencias := t_sentencias(
        'DELETE FROM Incidencia WHERE nombreH IS NOT NULL',
        'DELETE FROM AllegadaA',
        'DELETE FROM SeConformaPor',
        'DELETE FROM Recorrido',
        'DELETE FROM Ruta'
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

-- Eventos y sedes (M1). Se borran antes de Hito para no dejar referencias.
DELETE FROM esSedeDe;
DELETE FROM Evento;

-- Horario, Pertenece y PuntoAnclaje se limpian por cascada desde Hito.
DELETE FROM Hito;
DELETE FROM Categoria;
DELETE FROM Parroquia;
DELETE FROM Municipio;
DELETE FROM Estado;

ALTER TRIGGER trg_parroquia_min_municipio ENABLE;
ALTER TRIGGER trg_municipio_min_estado ENABLE;
ALTER TRIGGER trg_essede_min_hito ENABLE;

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
INSERT INTO Estado (nombreE) 
    VALUES ('Lara');
INSERT INTO Estado (nombreE) 
    VALUES ('Carabobo');
INSERT INTO Estado (nombreE) 
    VALUES ('Aragua');
INSERT INTO Estado (nombreE) 
    VALUES ('Anzoategui');
INSERT INTO Estado (nombreE) 
    VALUES ('Tachira');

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
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Iribarren', 'Lara');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Palavecino', 'Lara');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Jimenez', 'Lara');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Valencia', 'Carabobo');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Naguanagua', 'Carabobo');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Puerto Cabello', 'Carabobo');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Girardot', 'Aragua');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Mario Briceno Iragorry', 'Aragua');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Simon Bolivar', 'Anzoategui');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Diego Bautista Urbaneja', 'Anzoategui');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('San Cristobal', 'Tachira');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Cardenas', 'Tachira');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Baruta', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Guaicaipuro', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Los Taques', 'Falcon');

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
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Candelaria', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Recreo', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('La Pastora', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Los Teques', 'Guaicaipuro', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Iribarren', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Concepcion', 'Iribarren', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Rosa', 'Iribarren', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Cabudare', 'Palavecino', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Juan Bautista Rodriguez', 'Jimenez', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Valencia', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Jose', 'Valencia', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Blas', 'Valencia', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Naguanagua', 'Naguanagua', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Los Tacarigua', 'Girardot', 'Aragua');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Limon', 'Mario Briceno Iragorry', 'Aragua');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Lecheria', 'Diego Bautista Urbaneja', 'Anzoategui');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Juan Bautista', 'San Cristobal', 'Tachira');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('T?riba', 'Cardenas', 'Tachira');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Canaima', 'Gran Sabana', 'Bolivar');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Agua Verde', 'Maneiro', 'Nueva Esparta');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Jadacaquiva', 'Miranda', 'Falcon');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Judibana', 'Los Taques', 'Falcon');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Milla', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Caracciolo Parra Perez', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Los Nevados', 'Libertador', 'Merida');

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
INSERT INTO Categoria (nombreC) 
    VALUES ('Fortificacion Militar');
INSERT INTO Categoria (nombreC) 
    VALUES ('Religioso');
-- 5. HITOS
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
INSERT INTO Hito 
    VALUES ('Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.508200, -66.905100, 930.00);
INSERT INTO Hito 
    VALUES ('Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.508200, -66.905100, 1085.00);
INSERT INTO Hito 
    VALUES ('Antiguo Mercado de San Jose', 'San Jose', 'Libertador', 'Distrito Capital', 'cerrado permanentemente', 'N', 10.509100, -66.906400, 932.00);
INSERT INTO Hito 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'disponible', 'N', 10.496389, -66.843056, 865.00);
INSERT INTO Hito 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'disponible', 'S', 10.478333, -66.805833, 845.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'disponible', 'S', 10.423889, -66.825833, 1140.00);
INSERT INTO Hito 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'disponible', 'N', 8.597500, -71.143611, 1630.00);
INSERT INTO Hito 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'clausurado temporalmente', 'N', 8.545833, -71.050278, 4765.00);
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
INSERT INTO Hito 
    VALUES ('Plaza Venezuela', 'El Recreo', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.497222, -66.884722, 890.00);
INSERT INTO Hito 
    VALUES ('Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.506389, -66.925556, 940.00);
INSERT INTO Hito 
    VALUES ('Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.505833, -66.914167, 920.00);
INSERT INTO Hito 
    VALUES ('Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital', 'en restauracion', 'N', 10.498889, -66.900000, 895.00);
INSERT INTO Hito 
    VALUES ('Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.492500, -66.888889, 870.00);
INSERT INTO Hito 
    VALUES ('El Calvario Parque Ezequiel Zamora', 'La Pastora', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.508333, -66.923333, 980.00);
INSERT INTO Hito 
    VALUES ('Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.503611, -66.916944, 915.00);
INSERT INTO Hito 
    VALUES ('Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda', 'disponible', 'N', 10.433889, -66.864167, 980.00);
INSERT INTO Hito 
    VALUES ('Pueblo de Los Teques', 'Los Teques', 'Guaicaipuro', 'Miranda', 'disponible', 'S', 10.344167, -67.043056, 1169.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Chacao', 'Chacao', 'Chacao', 'Miranda', 'disponible', 'S', 10.496111, -66.853333, 865.00);
INSERT INTO Hito 
    VALUES ('Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda', 'en restauracion', 'N', 10.487222, -66.828611, 860.00);
INSERT INTO Hito 
    VALUES ('Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida', 'disponible', 'N', 8.592500, -71.150833, 1635.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida', 'disponible', 'S', 8.597222, -71.144722, 1630.00);
INSERT INTO Hito 
    VALUES ('Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida', 'disponible', 'N', 8.596389, -71.148056, 1625.00);
INSERT INTO Hito 
    VALUES ('Parque Nacional Sierra Nevada', 'Mucuruba', 'Santos Marquina', 'Merida', 'disponible', 'S', 8.560000, -71.060000, 3500.00);
INSERT INTO Hito 
    VALUES ('Pueblo de Los Nevados', 'Los Nevados', 'Libertador', 'Merida', 'clausurado temporalmente', 'S', 8.468611, -71.071389, 2710.00);
INSERT INTO Hito 
    VALUES ('Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida', 'clausurado temporalmente', 'N', 8.625000, -71.153333, 1700.00);
INSERT INTO Hito 
    VALUES ('Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara', 'disponible', 'N', 10.073889, -69.322778, 566.00);
INSERT INTO Hito 
    VALUES ('Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara', 'disponible', 'S', 10.067778, -69.318889, 565.00);
INSERT INTO Hito 
    VALUES ('Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara', 'en restauracion', 'N', 10.064167, -69.320556, 564.00);
INSERT INTO Hito 
    VALUES ('Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara', 'en restauracion', 'N', 10.069722, -69.285556, 570.00);
INSERT INTO Hito 
    VALUES ('Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara', 'cerrado permanentemente', 'N', 10.071389, -69.294444, 568.00);
INSERT INTO Hito 
    VALUES ('Iglesia de Santa Rosa', 'Santa Rosa', 'Iribarren', 'Lara', 'disponible', 'S', 10.063889, -69.321667, 564.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Cabudare', 'Cabudare', 'Palavecino', 'Lara', 'disponible', 'S', 10.030556, -69.261111, 500.00);
INSERT INTO Hito 
    VALUES ('Monumento a la Batalla de Quibor', 'Juan Bautista Rodriguez', 'Jimenez', 'Lara', 'disponible', 'S', 9.928333, -69.620556, 650.00);
INSERT INTO Hito 
    VALUES ('Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo', 'disponible', 'N', 10.006389, -68.173889, 480.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'disponible', 'S', 10.180556, -68.003889, 478.00);
INSERT INTO Hito 
    VALUES ('Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo', 'clausurado temporalmente', 'N', 10.181389, -68.002778, 478.00);
INSERT INTO Hito 
    VALUES ('Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'en restauracion', 'N', 10.179722, -68.005000, 478.00);
INSERT INTO Hito 
    VALUES ('Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'disponible', 'N', 10.463889, -68.012778, 180.00);
INSERT INTO Hito 
    VALUES ('Calle de los Lanceros', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'disponible', 'S', 10.473333, -68.015556, 5.00);
INSERT INTO Hito 
    VALUES ('Parque Negra Hipolita', 'Naguanagua', 'Naguanagua', 'Carabobo', 'disponible', 'S', 10.256944, -68.013889, 497.00);
INSERT INTO Hito 
    VALUES ('Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'disponible', 'N', 10.246389, -67.596111, 445.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'disponible', 'S', 10.246944, -67.595833, 445.00);
INSERT INTO Hito 
    VALUES ('Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua', 'cerrado permanentemente', 'N', 10.252778, -67.603889, 442.00);
INSERT INTO Hito 
    VALUES ('Colonia Tovar Centro Historico', 'El Limon', 'Mario Briceno Iragorry', 'Aragua', 'disponible', 'S', 10.405833, -67.289444, 1800.00);
INSERT INTO Hito 
    VALUES ('Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'disponible', 'N', 10.136667, -64.686111, 10.00);
INSERT INTO Hito 
    VALUES ('Puente Angostura Historico', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'clausurado temporalmente', 'S', 8.145556, -63.543889, 50.00);
INSERT INTO Hito 
    VALUES ('Playa Mansa de Lecheria', 'Lecheria', 'Diego Bautista Urbaneja', 'Anzoategui', 'disponible', 'S', 10.197222, -64.692778, 2.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'disponible', 'S', 7.766944, -72.225000, 825.00);
INSERT INTO Hito 
    VALUES ('Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'disponible', 'N', 7.767500, -72.224444, 825.00);
INSERT INTO Hito 
    VALUES ('Puente Libertador', 'San Juan Bautista', 'San Cristobal', 'Tachira', 'disponible', 'S', 7.771111, -72.230000, 820.00);
INSERT INTO Hito 
    VALUES ('Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira', 'disponible', 'N', 7.818611, -72.226389, 860.00);
INSERT INTO Hito 
    VALUES ('Cerro Santa Ana Paraguan?', 'Santa Ana', 'Miranda', 'Falcon', 'disponible', 'S', 11.816944, -69.949444, 830.00);
INSERT INTO Hito 
    VALUES ('Playa El Agua', 'Agua Verde', 'Maneiro', 'Nueva Esparta', 'disponible', 'S', 11.145556, -63.863333, 3.00);
INSERT INTO Hito 
    VALUES ('Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar', 'disponible', 'S', 6.241389, -62.850833, 400.00);
INSERT INTO Hito 
    VALUES ('Salto Angel Mirador', 'Canaima', 'Gran Sabana', 'Bolivar', 'cerrado permanentemente', 'S', 5.967500, -62.535556, 979.00);
INSERT INTO Hito 
    VALUES ('Monumento Natural M?danos de Coro', 'Judibana', 'Los Taques', 'Falcon', 'disponible', 'S', 11.456111, -69.683056, 10.00);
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
INSERT INTO Pertenece 
    VALUES ('Plaza Venezuela', 'El Recreo', 'Libertador', 'Distrito Capital', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('El Calvario Parque Ezequiel Zamora', 'La Pastora', 'Libertador', 'Distrito Capital', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('El Calvario Parque Ezequiel Zamora', 'La Pastora', 'Libertador', 'Distrito Capital', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Teques', 'Los Teques', 'Guaicaipuro', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Teques', 'Los Teques', 'Guaicaipuro', 'Miranda', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Chacao', 'Chacao', 'Chacao', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Chacao', 'Chacao', 'Chacao', 'Miranda', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Parque Nacional Sierra Nevada', 'Mucuruba', 'Santos Marquina', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Nevados', 'Los Nevados', 'Libertador', 'Merida', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Nevados', 'Los Nevados', 'Libertador', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Iglesia de Santa Rosa', 'Santa Rosa', 'Iribarren', 'Lara', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Cabudare', 'Cabudare', 'Palavecino', 'Lara', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Monumento a la Batalla de Quibor', 'Juan Bautista Rodriguez', 'Jimenez', 'Lara', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'Fortificacion Militar');
INSERT INTO Pertenece 
    VALUES ('Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Calle de los Lanceros', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Parque Negra Hipolita', 'Naguanagua', 'Naguanagua', 'Carabobo', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Parque Negra Hipolita', 'Naguanagua', 'Naguanagua', 'Carabobo', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Colonia Tovar Centro Historico', 'El Limon', 'Mario Briceno Iragorry', 'Aragua', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Colonia Tovar Centro Historico', 'El Limon', 'Mario Briceno Iragorry', 'Aragua', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'Fortificacion Militar');
INSERT INTO Pertenece 
    VALUES ('Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Puente Angostura Historico', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Playa Mansa de Lecheria', 'Lecheria', 'Diego Bautista Urbaneja', 'Anzoategui', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Puente Libertador', 'San Juan Bautista', 'San Cristobal', 'Tachira', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Cerro Santa Ana Paraguan?', 'Santa Ana', 'Miranda', 'Falcon', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Cerro Santa Ana Paraguan?', 'Santa Ana', 'Miranda', 'Falcon', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Playa El Agua', 'Agua Verde', 'Maneiro', 'Nueva Esparta', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Salto Angel Mirador', 'Canaima', 'Gran Sabana', 'Bolivar', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Monumento Natural M?danos de Coro', 'Judibana', 'Los Taques', 'Falcon', 'Patrimonio Natural');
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
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '14:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Lunes', '09:00', '15:00', 'Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '15:00', 'Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '15:00', 'Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '17:00', 'Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '10:00', '17:00', 'Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '10:00', '17:00', 'Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '16:00', 'Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '16:00', 'Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '15:00', 'Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Lunes', '07:00', '18:00', 'Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '07:00', '18:00', 'Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Domingo', '07:00', '13:00', 'Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '17:00', 'Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '17:00', 'Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '17:00', 'Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '18:00', 'Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '18:00', 'Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '18:00', 'Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '16:00', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '16:00', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Sabado', '08:00', '16:00', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Lunes', '07:00', '17:00', 'Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Miercoles', '07:00', '17:00', 'Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Sabado', '07:00', '15:00', 'Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '15:00', 'Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '15:00', 'Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Lunes', '08:00', '17:00', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Miercoles', '08:00', '17:00', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Domingo', '07:00', '12:00', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '17:00', 'Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '18:00', 'Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '16:30', 'Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '16:30', 'Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '15:00', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Lunes', '08:30', '16:30', 'Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Miercoles', '08:30', '16:30', 'Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '17:00', 'Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '17:00', 'Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:30', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '17:00', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '17:00', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '15:00', 'Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '14:00', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Horario 
    VALUES ('Lunes', '07:00', '18:00', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Horario 
    VALUES ('Miercoles', '07:00', '18:00', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Horario 
    VALUES ('Domingo', '07:00', '13:00', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Horario 
    VALUES ('Lunes', '06:30', '18:00', 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
INSERT INTO Horario 
    VALUES ('Sabado', '06:30', '18:00', 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
INSERT INTO Horario 
    VALUES ('Domingo', '06:30', '14:00', 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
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
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.30, 0.00, 45.00, 10.500833, -66.896944, 2.00, 0.00, 35.00, 'RA_ESCULTURA_BELLAS_ARTES_3D', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.20, 0.00, 90.00, 10.506389, -66.925556, 1.80, 0.00, 40.00, 'RA_MAUSOLEO_CUARTEL_3D', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.50, 10.00, 135.00, 8.597500, -71.143611, 2.50, 5.00, 30.00, 'RA_FACHADA_CATEDRAL_MERIDA_3D', 'Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (2.20, 0.00, 60.00, 8.592500, -71.150833, 3.00, -5.00, 50.00, 'RA_CABINA_TELEFERICO_3D', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.10, 0.00, 180.00, 10.073889, -69.322778, 1.50, 0.00, 25.00, 'RA_VITRAL_CATEDRAL_BARQUISIMETO_3D', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.80, 15.00, 210.00, 10.067778, -69.318889, 2.00, 0.00, 45.00, 'RA_SOL_NACIENTE_3D', 'Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.60, 0.00, 300.00, 10.006389, -68.173889, 2.20, 0.00, 60.00, 'RA_ARCO_CARABOBO_3D', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.40, 5.00, 120.00, 10.463889, -68.012778, 3.50, -8.00, 55.00, 'RA_CANON_FORTIN_SOLANO_3D', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.25, 0.00, 270.00, 10.246389, -67.596111, 1.60, 0.00, 30.00, 'RA_MAUSOLEO_MARACAY_3D', 'Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.35, 0.00, 90.00, 10.136667, -64.686111, 2.00, 0.00, 35.00, 'RA_CASA_FUERTE_BARCELONA_3D', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.15, 0.00, 160.00, 7.767500, -72.224444, 1.80, 0.00, 28.00, 'RA_CATEDRAL_SAN_CRISTOBAL_3D', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.70, 20.00, 45.00, 11.036389, -63.865278, 3.00, -5.00, 50.00, 'RA_CASTILLO_SANTA_ROSA_3D', 'Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (2.00, 0.00, 30.00, 5.424167, -61.216389, 1.50, 0.00, 70.00, 'RA_SALTO_KAMA_MERU_3D', 'Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.90, 0.00, 75.00, 11.456111, -69.683056, 1.20, 0.00, 80.00, 'RA_MEDANOS_CORO_3D', 'Monumento Natural M?danos de Coro', 'Judibana', 'Los Taques', 'Falcon');

-- 9. EVENTOS Y SEDES (Regla 8: todo evento tiene al menos un hito como sede)
DECLARE
    v_idE NUMBER;
BEGIN
    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival de Patrimonio de Caracas',
            'Jornada de puertas abiertas en hitos historicos del centro de Caracas.',
            DATE '2026-11-20', DATE '2026-11-22')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Ruta de los Castillos de Nueva Esparta',
            'Recorrido guiado por las fortificaciones coloniales de la isla.',
            DATE '2026-12-05', DATE '2026-12-06')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Feria del Sol de Merida',
            'Celebracion cultural andina con desfiles y actividades turisticas.',
            DATE '2027-02-10', DATE '2027-02-15')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Jornadas de Historia Carabobena',
            'Conmemoracion de la Batalla de Carabobo con actos civicos y recreaciones.',
            DATE '2027-06-24', DATE '2027-06-24')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival de la Divina Pastora',
            'Procesion y actividades religiosas y culturales en Barquisimeto.',
            DATE '2027-01-14', DATE '2027-01-14')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Encuentro de Patrimonio del Caribe',
            'Muestra de patrimonio costero y fortificaciones coloniales.',
            DATE '2027-04-18', DATE '2027-04-20')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival de Sabana y Tepuy',
            'Eventos ecoturisticos en la Gran Sabana.',
            DATE '2027-08-05', DATE '2027-08-07')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Semana Santa en los Andes',
            'Recorrido religioso y cultural por templos tachirenses.',
            DATE '2027-03-28', DATE '2027-04-04')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
END;
/

COMMIT;