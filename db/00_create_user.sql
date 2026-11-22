-- Autor: Amelie Moreno
-- Descripcion: crea el usuario de trabajo del proyecto (ejecutar con la conexion admin)

CREATE USER rutas IDENTIFIED BY "CAMBIAR_CLAVE"
  DEFAULT TABLESPACE users QUOTA UNLIMITED ON users;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE PROCEDURE, CREATE TRIGGER, CREATE ROLE TO rutas;