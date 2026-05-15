/*
    Usuario de solo lectura para Metabase sobre ClinicaIntegralDW.
    Ejecutar despues de aplicar la migracion de Semana 7.
*/

USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.sql_logins WHERE name = 'ClinicaMetabaseReader')
BEGIN
    CREATE LOGIN ClinicaMetabaseReader
    WITH PASSWORD = 'Metabase_2026_Read!',
         CHECK_POLICY = ON,
         CHECK_EXPIRATION = OFF;
END;
GO

USE ClinicaIntegralDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'ClinicaMetabaseReader')
    CREATE USER ClinicaMetabaseReader FOR LOGIN ClinicaMetabaseReader;
GO

GRANT SELECT ON SCHEMA::dbo TO ClinicaMetabaseReader;
GO
