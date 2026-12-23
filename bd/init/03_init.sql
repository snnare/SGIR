-- ==============================================================================
-- SGIR - INICIALIZACIÓN OPCIONAL DE INFRAESTRUCTURA DE LABORATORIO (03_init.sql)
-- Idempotente: resuelve IDs dinámicamente sin depender del orden de inserción
-- ==============================================================================

-- 1. REGISTRO DE SERVIDORES DEL LABORATORIO (nombres de servicio Compose)
INSERT INTO Servidor (nombre_servidor, direccion_ip, es_legacy, monitoreo_host, monitoreo_db, id_nivel_criticidad, id_estado_servidor)
VALUES
  ('Servidor PostgreSQL Core', 'db',            FALSE, FALSE, TRUE,  4, 1),
  ('Servidor MySQL 5 Legacy',  'mysql5',        TRUE,  FALSE, TRUE,  3, 1),
  ('Servidor MySQL 8 Modern',  'mysql8',        FALSE, FALSE, TRUE,  3, 1),
  ('Servidor Oracle 21c XE',   'oracle21c',     FALSE, FALSE, TRUE,  4, 1),
  ('Servidor MongoDB NoSQL',   'mongodb',       FALSE, FALSE, TRUE,  2, 1),
  ('SSH Gateway Server',       'ssh_server',    FALSE, TRUE,  FALSE, 1, 1),
  ('Nodo Ubuntu Stable',       'ubuntu_stable', FALSE, TRUE,  FALSE, 2, 1),
  ('Nodo Fedora Latest',       'fedora_latest', FALSE, TRUE,  FALSE, 2, 1)
ON CONFLICT (direccion_ip) DO NOTHING;

-- 2. REGISTRO DE INSTANCIAS DBMS (resolución dinámica de id_servidor e id_dbms)
INSERT INTO Instancia_DBMS (nombre_instancia, puerto, id_servidor, id_dbms, id_estado_instancia, parametros_conexion)
SELECT v.nombre_instancia, v.puerto, s.id_servidor, d.id_dbms, 1, v.parametros_conexion
FROM (VALUES
  ('PostgreSQL Instance', 5432,  'db',        'PostgreSQL',      '16.0',      '{"database": "sgir_db", "user": "sgir"}'::jsonb),
  ('MySQL 5.7 Instance',  3306,  'mysql5',    'MySQL',           '5.7',       '{"database": "sgir_db_5"}'::jsonb),
  ('MySQL 8.0 Instance',  3306,  'mysql8',    'MySQL',           '8.0',       '{"database": "sgir_db_8"}'::jsonb),
  ('Oracle 21c XE',       1521,  'oracle21c', 'Oracle Database', '[10g,19c]', '{"service_name": "XEPDB1"}'::jsonb),
  ('MongoDB Cluster 0',   27017, 'mongodb',   'MongoDB',         '8.0',       '{"authSource": "admin"}'::jsonb)
) AS v(nombre_instancia, puerto, ip, nombre_dbms, version_dbms, parametros_conexion)
JOIN Servidor s ON s.direccion_ip = v.ip
JOIN DBMS d ON d.nombre_dbms = v.nombre_dbms AND d.version = v.version_dbms
ON CONFLICT (id_servidor, puerto, nombre_instancia) DO NOTHING;

-- 3. BASES DE DATOS INICIALES
INSERT INTO Base_de_Datos (nombre_base, id_instancia, id_estado_bd)
SELECT v.nombre_base, i.id_instancia, 1
FROM (VALUES
  ('sgir_db',   'PostgreSQL Instance'),
  ('sgir_db_5', 'MySQL 5.7 Instance'),
  ('sgir_db_8', 'MySQL 8.0 Instance'),
  ('XEPDB1',    'Oracle 21c XE'),
  ('admin',     'MongoDB Cluster 0')
) AS v(nombre_base, nombre_instancia)
JOIN Instancia_DBMS i ON i.nombre_instancia = v.nombre_instancia
ON CONFLICT (id_instancia, nombre_base) DO NOTHING;
