-- =====================================================================
-- Script: ORACLE VERSION
-- =====================================================================

SELECT table_name
FROM user_tables
ORDER BY table_name;

SELECT banner FROM v$version;