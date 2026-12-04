-- =====================================================================
-- Script: DROP TABLES, PROCEDURES, VIEWS, TRIGGERS, SEQUENCES
-- =====================================================================

BEGIN
  -- 1. Borrar vistas
  FOR r IN (SELECT view_name FROM user_views) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP VIEW "' || r.view_name || '"';
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
  END LOOP;

  -- 2. Borrar procedimientos, funciones y paquetes
  FOR r IN (
    SELECT object_name, object_type
    FROM user_objects
    WHERE object_type IN ('PROCEDURE', 'FUNCTION', 'PACKAGE')
  ) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP ' || r.object_type || ' "' || r.object_name || '"';
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
  END LOOP;

  -- 3. Borrar tablas (y sus restricciones, índices, LOBs, triggers de tabla e IDENTITY)
  FOR r IN (SELECT table_name FROM user_tables) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP TABLE "' || r.table_name || '" CASCADE CONSTRAINTS PURGE';
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
  END LOOP;

  -- 4. Borrar triggers restantes (por ejemplo, a nivel de esquema/BD)
  FOR r IN (SELECT trigger_name FROM user_triggers) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP TRIGGER "' || r.trigger_name || '"';
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
  END LOOP;

  -- 5. Borrar solo secuencias creadas por el usuario (no generadas por el sistema)
  FOR r IN (
    SELECT o.object_name AS sequence_name
    FROM user_objects o
    WHERE o.object_type = 'SEQUENCE'
      AND o.generated = 'N'
  ) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP SEQUENCE "' || r.sequence_name || '"';
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
  END LOOP;
END;
/