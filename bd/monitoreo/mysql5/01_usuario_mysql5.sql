-- Create the monitoring user with least privilege for MySQL 5.7
CREATE USER IF NOT EXISTS 'sgir_monitoreo'@'%' IDENTIFIED BY '123Nokia$';

-- Grant access to check global status, variables, processlist, and databases
GRANT SELECT, PROCESS, SHOW DATABASES, REPLICATION CLIENT ON *.* TO 'sgir_monitoreo'@'%';

-- Grant access to Information Schema & Performance Schema
GRANT SELECT ON information_schema.* TO 'sgir_monitoreo'@'%';
GRANT SELECT ON performance_schema.* TO 'sgir_monitoreo'@'%';

FLUSH PRIVILEGES;
