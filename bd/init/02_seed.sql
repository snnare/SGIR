-- ==============================================================================
-- SEED DATA - SGIR (PRODUCCIÓN/SIMULACIÓN SRE)
-- Idempotente: puede re-ejecutarse sin fallar por duplicados
-- ==============================================================================

-- 1. CATÁLOGOS BASE
INSERT INTO Estado_General (nombre_estado) VALUES
('Activo'), ('Inactivo'), ('Pendiente'), ('Éxito'), ('Fallo'), ('Abierta'), ('Cerrada'), ('En Progreso'), ('Expirado')
ON CONFLICT (nombre_estado) DO NOTHING;

INSERT INTO Rol_Usuario (nombre_rol) VALUES
('Administrador DBA'), ('Operador de Monitoreo'), ('Auditor TI')
ON CONFLICT (nombre_rol) DO NOTHING;

INSERT INTO Nivel_Criticidad (nombre_nivel, descripcion) VALUES
('Bajo', 'Pruebas'), ('Medio', 'Interno'), ('Alto', 'Institucional'), ('Crítico', 'Misión Crítica')
ON CONFLICT (nombre_nivel) DO NOTHING;

INSERT INTO Tipo_Acceso (nombre_tipo) VALUES
('SSH'), ('DB Native'), ('SFTP')
ON CONFLICT (nombre_tipo) DO NOTHING;

INSERT INTO DBMS (nombre_dbms, version, descripcion)
SELECT v.nombre_dbms, v.version, v.descripcion
FROM (VALUES
    ('PostgreSQL', '16.0', 'DB de la App'),
    ('MySQL', '5.7', 'Legacy Infrastructure'),
    ('MySQL', '8.0', 'Modern Infrastructure'),
    ('Oracle Database', '[10g,19c]', 'Enterprise Data'),
    ('MongoDB', '8.0', 'NoSQL Metrics')
) AS v(nombre_dbms, version, descripcion)
WHERE NOT EXISTS (
    SELECT 1 FROM DBMS d WHERE d.nombre_dbms = v.nombre_dbms AND d.version = v.version
);

-- TABLAS COMPLETADAS SEGÚN REQUERIMIENTO
INSERT INTO Tipo_Respaldo (nombre_tipo) VALUES
('Completo'), ('Incremental'), ('Diferencial')
ON CONFLICT (nombre_tipo) DO NOTHING;

INSERT INTO Tipo_Almacenamiento (nombre_tipo) VALUES
('Disco Local'), ('Sharepoint')
ON CONFLICT (nombre_tipo) DO NOTHING;

INSERT INTO Nivel_Alerta (nombre_nivel) VALUES
('Informativo'), ('Advertencia'), ('Crítico'), ('Fatal')
ON CONFLICT (nombre_nivel) DO NOTHING;

INSERT INTO Tipo_Metrica (nombre_tipo, unidad_medida) VALUES
('Uso de CPU', '%'), ('Uso de Memoria', '%'), ('Espacio en Disco', 'GB'), ('Latencia de Red', 'ms'), ('IOPS', 'ops/s')
ON CONFLICT (nombre_tipo) DO NOTHING;

INSERT INTO Tipo_Evento_Auditoria (nombre_evento) VALUES
('Inicio de Sesión'), ('Cierre de Sesión'), ('Falla de Autenticación'), ('Creación de Usuario'), ('Modificación de Configuración'), ('Ejecución de Respaldo'), ('Restauración de Datos')
ON CONFLICT (nombre_evento) DO NOTHING;
