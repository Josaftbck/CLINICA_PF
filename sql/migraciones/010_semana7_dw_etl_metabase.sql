/*
    Semana 7 - Data Warehouse, ETL incremental, cubos y datasets Metabase
    Bases oficiales:
      - ClinicaIntegralOLTP: origen operacional
      - ClinicaIntegralDW: modelo estrella y analitica
*/

IF DB_ID('ClinicaIntegralDW') IS NULL
    CREATE DATABASE ClinicaIntegralDW;
GO

USE ClinicaIntegralDW;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* =========================
   MODELO DW BASE
   ========================= */

IF OBJECT_ID('dbo.DimFecha', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimFecha (
        IdFecha INT NOT NULL PRIMARY KEY,
        Fecha DATE NOT NULL UNIQUE,
        Anio INT NOT NULL,
        Mes INT NOT NULL,
        Dia INT NOT NULL,
        Semana INT NOT NULL,
        Hora INT NULL
    );
END;
GO

IF OBJECT_ID('dbo.DimSede', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimSede (
        IdSedeDW INT IDENTITY(1,1) PRIMARY KEY,
        IdSedeOLTP INT NOT NULL UNIQUE,
        Codigo NVARCHAR(30) NOT NULL,
        Nombre NVARCHAR(120) NOT NULL
    );
END;
GO

IF OBJECT_ID('dbo.DimServicio', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimServicio (
        IdServicioDW INT IDENTITY(1,1) PRIMARY KEY,
        IdServicioOLTP INT NOT NULL UNIQUE,
        IdEspecialidadOLTP INT NULL,
        Codigo NVARCHAR(30) NOT NULL,
        Nombre NVARCHAR(120) NOT NULL,
        CodigoEspecialidad NVARCHAR(30) NULL,
        NombreEspecialidad NVARCHAR(120) NULL
    );
END;
GO

IF COL_LENGTH('dbo.DimServicio', 'IdEspecialidadOLTP') IS NULL
    ALTER TABLE dbo.DimServicio ADD IdEspecialidadOLTP INT NULL;
IF COL_LENGTH('dbo.DimServicio', 'CodigoEspecialidad') IS NULL
    ALTER TABLE dbo.DimServicio ADD CodigoEspecialidad NVARCHAR(30) NULL;
IF COL_LENGTH('dbo.DimServicio', 'NombreEspecialidad') IS NULL
    ALTER TABLE dbo.DimServicio ADD NombreEspecialidad NVARCHAR(120) NULL;
GO

IF OBJECT_ID('dbo.DimMedico', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimMedico (
        IdMedicoDW INT IDENTITY(1,1) PRIMARY KEY,
        IdMedicoOLTP BIGINT NOT NULL UNIQUE,
        NombreMedico NVARCHAR(150) NOT NULL,
        IdEspecialidadOLTP INT NULL,
        NombreEspecialidad NVARCHAR(120) NULL
    );
END;
GO

IF COL_LENGTH('dbo.DimMedico', 'IdEspecialidadOLTP') IS NULL
    ALTER TABLE dbo.DimMedico ADD IdEspecialidadOLTP INT NULL;
IF COL_LENGTH('dbo.DimMedico', 'NombreEspecialidad') IS NULL
    ALTER TABLE dbo.DimMedico ADD NombreEspecialidad NVARCHAR(120) NULL;
GO

IF OBJECT_ID('dbo.DimPrioridadTurno', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimPrioridadTurno (
        IdPrioridadDW INT IDENTITY(1,1) PRIMARY KEY,
        IdPrioridadOLTP INT NOT NULL UNIQUE,
        Codigo NVARCHAR(30) NOT NULL,
        Nombre NVARCHAR(80) NOT NULL,
        OrdenPrioridad INT NULL,
        EsEspecial BIT NULL
    );
END;
GO

IF COL_LENGTH('dbo.DimPrioridadTurno', 'OrdenPrioridad') IS NULL
    ALTER TABLE dbo.DimPrioridadTurno ADD OrdenPrioridad INT NULL;
IF COL_LENGTH('dbo.DimPrioridadTurno', 'EsEspecial') IS NULL
    ALTER TABLE dbo.DimPrioridadTurno ADD EsEspecial BIT NULL;
GO

IF OBJECT_ID('dbo.DimPaciente', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimPaciente (
        IdPacienteDW BIGINT IDENTITY(1,1) PRIMARY KEY,
        IdPacienteOLTP BIGINT NOT NULL UNIQUE,
        CodigoPaciente NVARCHAR(30) NULL,
        Sexo CHAR(1) NULL,
        EsAdultoMayor BIT NULL,
        TieneDiscapacidad BIT NULL,
        EsEmbarazada BIT NULL
    );
END;
GO

IF COL_LENGTH('dbo.DimPaciente', 'CodigoPaciente') IS NULL
    ALTER TABLE dbo.DimPaciente ADD CodigoPaciente NVARCHAR(30) NULL;
GO

IF OBJECT_ID('dbo.DimMedicamento', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimMedicamento (
        IdMedicamentoDW INT IDENTITY(1,1) PRIMARY KEY,
        IdMedicamentoOLTP INT NOT NULL UNIQUE,
        Codigo NVARCHAR(30) NOT NULL,
        Nombre NVARCHAR(120) NOT NULL,
        IdPrincipioActivoOLTP INT NOT NULL,
        PrincipioActivo NVARCHAR(120) NOT NULL
    );
END;
GO

IF OBJECT_ID('dbo.DimDiagnostico', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimDiagnostico (
        IdDiagnosticoDW INT IDENTITY(1,1) PRIMARY KEY,
        IdDiagnosticoOLTP INT NOT NULL UNIQUE,
        Codigo NVARCHAR(30) NOT NULL,
        Nombre NVARCHAR(200) NOT NULL
    );
END;
GO

IF OBJECT_ID('dbo.FactCitas', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactCitas (
        IdFactCita BIGINT IDENTITY(1,1) PRIMARY KEY,
        IdCitaOLTP BIGINT NOT NULL,
        IdFecha INT NOT NULL,
        Hora INT NULL,
        IdSedeDW INT NOT NULL,
        IdServicioDW INT NOT NULL,
        IdMedicoDW INT NULL,
        IdPacienteDW BIGINT NULL,
        Estado NVARCHAR(30) NOT NULL,
        Canal NVARCHAR(30) NULL,
        CantidadCitas INT NOT NULL DEFAULT 1,
        SolicitadaEn DATETIME2 NOT NULL,
        ConfirmadaEn DATETIME2 NULL,
        CanceladaEn DATETIME2 NULL,
        SourceFechaCambio DATETIME2 NOT NULL
    );
END;
GO

IF COL_LENGTH('dbo.FactCitas', 'IdCitaOLTP') IS NULL
    ALTER TABLE dbo.FactCitas ADD IdCitaOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactCitas', 'Hora') IS NULL
    ALTER TABLE dbo.FactCitas ADD Hora INT NULL;
IF COL_LENGTH('dbo.FactCitas', 'Canal') IS NULL
    ALTER TABLE dbo.FactCitas ADD Canal NVARCHAR(30) NULL;
IF COL_LENGTH('dbo.FactCitas', 'SolicitadaEn') IS NULL
    ALTER TABLE dbo.FactCitas ADD SolicitadaEn DATETIME2 NULL;
IF COL_LENGTH('dbo.FactCitas', 'ConfirmadaEn') IS NULL
    ALTER TABLE dbo.FactCitas ADD ConfirmadaEn DATETIME2 NULL;
IF COL_LENGTH('dbo.FactCitas', 'CanceladaEn') IS NULL
    ALTER TABLE dbo.FactCitas ADD CanceladaEn DATETIME2 NULL;
IF COL_LENGTH('dbo.FactCitas', 'SourceFechaCambio') IS NULL
    ALTER TABLE dbo.FactCitas ADD SourceFechaCambio DATETIME2 NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FactCitas_IdCitaOLTP' AND object_id = OBJECT_ID('dbo.FactCitas'))
    CREATE UNIQUE INDEX UX_FactCitas_IdCitaOLTP ON dbo.FactCitas (IdCitaOLTP) WHERE IdCitaOLTP IS NOT NULL;
GO

IF OBJECT_ID('dbo.FactAtenciones', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactAtenciones (
        IdFactAtencion BIGINT IDENTITY(1,1) PRIMARY KEY,
        IdTurnoOLTP BIGINT NOT NULL,
        IdConsultaOLTP BIGINT NULL,
        IdCitaOLTP BIGINT NULL,
        IdFecha INT NOT NULL,
        Hora INT NULL,
        IdSedeDW INT NOT NULL,
        IdServicioDW INT NOT NULL,
        IdMedicoDW INT NULL,
        IdPrioridadDW INT NULL,
        IdPacienteDW BIGINT NULL,
        EstadoTurno NVARCHAR(30) NOT NULL,
        EstadoConsulta NVARCHAR(30) NULL,
        TiempoEsperaMin INT NULL,
        TiempoAtencionMin INT NULL,
        SlaCumplido BIT NULL,
        NoShowFlag BIT NOT NULL DEFAULT 0,
        CantidadAtenciones INT NOT NULL DEFAULT 1,
        SourceFechaCambio DATETIME2 NOT NULL
    );
END;
GO

IF COL_LENGTH('dbo.FactAtenciones', 'IdTurnoOLTP') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD IdTurnoOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'IdConsultaOLTP') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD IdConsultaOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'IdCitaOLTP') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD IdCitaOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'Hora') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD Hora INT NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'IdPacienteDW') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD IdPacienteDW BIGINT NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'EstadoTurno') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD EstadoTurno NVARCHAR(30) NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'EstadoConsulta') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD EstadoConsulta NVARCHAR(30) NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'SlaCumplido') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD SlaCumplido BIT NULL;
IF COL_LENGTH('dbo.FactAtenciones', 'NoShowFlag') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD NoShowFlag BIT NOT NULL CONSTRAINT DF_FactAtenciones_NoShowFlag DEFAULT 0;
IF COL_LENGTH('dbo.FactAtenciones', 'SourceFechaCambio') IS NULL
    ALTER TABLE dbo.FactAtenciones ADD SourceFechaCambio DATETIME2 NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FactAtenciones_IdTurnoOLTP' AND object_id = OBJECT_ID('dbo.FactAtenciones'))
    CREATE UNIQUE INDEX UX_FactAtenciones_IdTurnoOLTP ON dbo.FactAtenciones (IdTurnoOLTP) WHERE IdTurnoOLTP IS NOT NULL;
GO

IF OBJECT_ID('dbo.FactRecetas', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactRecetas (
        IdFactReceta BIGINT IDENTITY(1,1) PRIMARY KEY,
        IdDetalleRecetaOLTP BIGINT NOT NULL,
        IdRecetaOLTP BIGINT NOT NULL,
        IdFecha INT NOT NULL,
        Hora INT NULL,
        IdServicioDW INT NOT NULL,
        IdMedicoDW INT NULL,
        IdPacienteDW BIGINT NULL,
        IdMedicamentoDW INT NOT NULL,
        CantidadRecetas INT NOT NULL DEFAULT 1,
        CantidadMedicamentos INT NOT NULL DEFAULT 1,
        SourceFechaCambio DATETIME2 NOT NULL
    );
END;
GO

IF COL_LENGTH('dbo.FactRecetas', 'IdDetalleRecetaOLTP') IS NULL
    ALTER TABLE dbo.FactRecetas ADD IdDetalleRecetaOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactRecetas', 'IdRecetaOLTP') IS NULL
    ALTER TABLE dbo.FactRecetas ADD IdRecetaOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactRecetas', 'Hora') IS NULL
    ALTER TABLE dbo.FactRecetas ADD Hora INT NULL;
IF COL_LENGTH('dbo.FactRecetas', 'IdPacienteDW') IS NULL
    ALTER TABLE dbo.FactRecetas ADD IdPacienteDW BIGINT NULL;
IF COL_LENGTH('dbo.FactRecetas', 'IdMedicamentoDW') IS NULL
    ALTER TABLE dbo.FactRecetas ADD IdMedicamentoDW INT NULL;
IF COL_LENGTH('dbo.FactRecetas', 'CantidadMedicamentos') IS NULL
    ALTER TABLE dbo.FactRecetas ADD CantidadMedicamentos INT NOT NULL CONSTRAINT DF_FactRecetas_CantidadMedicamentos DEFAULT 1;
IF COL_LENGTH('dbo.FactRecetas', 'SourceFechaCambio') IS NULL
    ALTER TABLE dbo.FactRecetas ADD SourceFechaCambio DATETIME2 NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FactRecetas_IdDetalleRecetaOLTP' AND object_id = OBJECT_ID('dbo.FactRecetas'))
    CREATE UNIQUE INDEX UX_FactRecetas_IdDetalleRecetaOLTP ON dbo.FactRecetas (IdDetalleRecetaOLTP) WHERE IdDetalleRecetaOLTP IS NOT NULL;
GO

IF OBJECT_ID('dbo.FactOrdenes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactOrdenes (
        IdFactOrden BIGINT IDENTITY(1,1) PRIMARY KEY,
        IdOrdenOLTP BIGINT NOT NULL,
        IdFecha INT NOT NULL,
        Hora INT NULL,
        IdServicioDW INT NOT NULL,
        IdMedicoDW INT NULL,
        IdPacienteDW BIGINT NULL,
        IdTipoOrdenOLTP INT NOT NULL,
        TipoOrden NVARCHAR(80) NOT NULL,
        CantidadOrdenes INT NOT NULL DEFAULT 1,
        Estado NVARCHAR(30) NOT NULL,
        SourceFechaCambio DATETIME2 NOT NULL
    );
END;
GO

IF COL_LENGTH('dbo.FactOrdenes', 'IdOrdenOLTP') IS NULL
    ALTER TABLE dbo.FactOrdenes ADD IdOrdenOLTP BIGINT NULL;
IF COL_LENGTH('dbo.FactOrdenes', 'Hora') IS NULL
    ALTER TABLE dbo.FactOrdenes ADD Hora INT NULL;
IF COL_LENGTH('dbo.FactOrdenes', 'IdPacienteDW') IS NULL
    ALTER TABLE dbo.FactOrdenes ADD IdPacienteDW BIGINT NULL;
IF COL_LENGTH('dbo.FactOrdenes', 'IdTipoOrdenOLTP') IS NULL
    ALTER TABLE dbo.FactOrdenes ADD IdTipoOrdenOLTP INT NULL;
IF COL_LENGTH('dbo.FactOrdenes', 'TipoOrden') IS NULL
    ALTER TABLE dbo.FactOrdenes ADD TipoOrden NVARCHAR(80) NULL;
IF COL_LENGTH('dbo.FactOrdenes', 'SourceFechaCambio') IS NULL
    ALTER TABLE dbo.FactOrdenes ADD SourceFechaCambio DATETIME2 NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FactOrdenes_IdOrdenOLTP' AND object_id = OBJECT_ID('dbo.FactOrdenes'))
    CREATE UNIQUE INDEX UX_FactOrdenes_IdOrdenOLTP ON dbo.FactOrdenes (IdOrdenOLTP) WHERE IdOrdenOLTP IS NOT NULL;
GO

IF OBJECT_ID('dbo.FactDiagnosticos', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactDiagnosticos (
        IdFactDiagnostico BIGINT IDENTITY(1,1) PRIMARY KEY,
        IdDiagnosticoConsultaOLTP BIGINT NOT NULL,
        IdConsultaOLTP BIGINT NOT NULL,
        IdFecha INT NOT NULL,
        Hora INT NULL,
        IdServicioDW INT NOT NULL,
        IdMedicoDW INT NULL,
        IdPacienteDW BIGINT NULL,
        IdDiagnosticoDW INT NOT NULL,
        TipoDiagnostico NVARCHAR(30) NOT NULL,
        CantidadDiagnosticos INT NOT NULL DEFAULT 1,
        SourceFechaCambio DATETIME2 NOT NULL
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FactDiagnosticos_IdDiagnosticoConsultaOLTP' AND object_id = OBJECT_ID('dbo.FactDiagnosticos'))
    CREATE UNIQUE INDEX UX_FactDiagnosticos_IdDiagnosticoConsultaOLTP ON dbo.FactDiagnosticos (IdDiagnosticoConsultaOLTP);
GO

IF OBJECT_ID('dbo.CuboAtencionesDiaSedeEspecialidad', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CuboAtencionesDiaSedeEspecialidad (
        IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
        Fecha DATE NOT NULL,
        Sede NVARCHAR(120) NOT NULL,
        Servicio NVARCHAR(120) NOT NULL,
        Especialidad NVARCHAR(120) NULL,
        Atenciones INT NOT NULL,
        EsperaPromedioMin DECIMAL(10,2) NULL,
        SlaPorcentaje DECIMAL(10,2) NULL
    );
END;
GO

IF COL_LENGTH('dbo.CuboAtencionesDiaSedeEspecialidad', 'Especialidad') IS NULL
    ALTER TABLE dbo.CuboAtencionesDiaSedeEspecialidad ADD Especialidad NVARCHAR(120) NULL;
GO

IF OBJECT_ID('dbo.CuboEsperaHoraSede', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CuboEsperaHoraSede (
        IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
        Fecha DATE NOT NULL,
        Hora INT NOT NULL,
        Sede NVARCHAR(120) NOT NULL,
        EsperaPromedioMin DECIMAL(10,2) NULL
    );
END;
GO

IF OBJECT_ID('dbo.CuboPrioridadesSemanaSede', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CuboPrioridadesSemanaSede (
        IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
        Anio INT NOT NULL,
        Semana INT NOT NULL,
        Sede NVARCHAR(120) NOT NULL,
        Prioridad NVARCHAR(80) NOT NULL,
        Cantidad INT NOT NULL,
        Porcentaje DECIMAL(10,2) NULL
    );
END;
GO

IF COL_LENGTH('dbo.CuboPrioridadesSemanaSede', 'Porcentaje') IS NULL
    ALTER TABLE dbo.CuboPrioridadesSemanaSede ADD Porcentaje DECIMAL(10,2) NULL;
GO

IF OBJECT_ID('dbo.CuboRecetasMesEspecialidad', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CuboRecetasMesEspecialidad (
        IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
        Anio INT NOT NULL,
        Mes INT NOT NULL,
        Servicio NVARCHAR(120) NOT NULL,
        Especialidad NVARCHAR(120) NULL,
        Medicamento NVARCHAR(120) NULL,
        CantidadRecetas INT NOT NULL
    );
END;
GO

IF COL_LENGTH('dbo.CuboRecetasMesEspecialidad', 'Especialidad') IS NULL
    ALTER TABLE dbo.CuboRecetasMesEspecialidad ADD Especialidad NVARCHAR(120) NULL;
IF COL_LENGTH('dbo.CuboRecetasMesEspecialidad', 'Medicamento') IS NULL
    ALTER TABLE dbo.CuboRecetasMesEspecialidad ADD Medicamento NVARCHAR(120) NULL;
GO

IF OBJECT_ID('dbo.ControlEtl', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ControlEtl (
        Proceso NVARCHAR(80) NOT NULL PRIMARY KEY,
        UltimoWatermark DATETIME2 NULL,
        UltimaEjecucion DATETIME2 NULL,
        Estado NVARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
        FilasAfectadas INT NOT NULL DEFAULT 0,
        Mensaje NVARCHAR(500) NULL
    );
END;
GO

IF OBJECT_ID('dbo.LogEtl', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LogEtl (
        IdLogEtl BIGINT IDENTITY(1,1) PRIMARY KEY,
        Proceso NVARCHAR(80) NOT NULL,
        Inicio DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Fin DATETIME2 NULL,
        Estado NVARCHAR(30) NOT NULL,
        FilasAfectadas INT NOT NULL DEFAULT 0,
        Mensaje NVARCHAR(1000) NULL
    );
END;
GO

IF OBJECT_ID('dbo.sp_RefrescarCubosSemana7', 'P') IS NULL
    EXEC('CREATE PROCEDURE dbo.sp_RefrescarCubosSemana7 AS BEGIN SET NOCOUNT ON; END');
GO

/* =========================
   ETL INCREMENTAL
   ========================= */

CREATE OR ALTER PROCEDURE dbo.sp_EtlClinicaIntegral_Incremental
    @VentanaReprocesoMinutos INT = 10,
    @ForzarFull BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @Proceso NVARCHAR(80) = 'DW_SEMANA7_INCREMENTAL',
        @Inicio DATETIME2 = SYSDATETIME(),
        @WatermarkAnterior DATETIME2,
        @Desde DATETIME2,
        @Hasta DATETIME2 = SYSDATETIME(),
        @Filas INT = 0,
        @IdLog BIGINT;

    IF NOT EXISTS (SELECT 1 FROM dbo.ControlEtl WHERE Proceso = @Proceso)
        INSERT INTO dbo.ControlEtl (Proceso, UltimoWatermark, Estado)
        VALUES (@Proceso, CONVERT(DATETIME2, '2000-01-01'), 'PENDIENTE');

    SELECT @WatermarkAnterior = UltimoWatermark
    FROM dbo.ControlEtl WITH (UPDLOCK, HOLDLOCK)
    WHERE Proceso = @Proceso;

    SET @Desde = CASE
        WHEN @ForzarFull = 1 THEN CONVERT(DATETIME2, '2000-01-01')
        ELSE DATEADD(MINUTE, -ABS(ISNULL(@VentanaReprocesoMinutos, 10)), ISNULL(@WatermarkAnterior, CONVERT(DATETIME2, '2000-01-01')))
    END;

    INSERT INTO dbo.LogEtl (Proceso, Inicio, Estado, Mensaje)
    VALUES (@Proceso, @Inicio, 'EN_PROCESO', CONCAT('Desde ', CONVERT(NVARCHAR(30), @Desde, 126), ' hasta ', CONVERT(NVARCHAR(30), @Hasta, 126)));

    SET @IdLog = SCOPE_IDENTITY();

    BEGIN TRY
        /* Dimensiones pequenas: sincronizacion completa */
        MERGE dbo.DimSede AS tgt
        USING (
            SELECT IdSede, Codigo, Nombre
            FROM ClinicaIntegralOLTP.cat.Sedes
        ) AS src
        ON tgt.IdSedeOLTP = src.IdSede
        WHEN MATCHED THEN UPDATE SET Codigo = src.Codigo, Nombre = src.Nombre
        WHEN NOT MATCHED THEN INSERT (IdSedeOLTP, Codigo, Nombre) VALUES (src.IdSede, src.Codigo, src.Nombre);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.DimServicio AS tgt
        USING (
            SELECT s.IdServicio, s.IdEspecialidad, s.Codigo, s.Nombre, e.Codigo AS CodigoEspecialidad, e.Nombre AS NombreEspecialidad
            FROM ClinicaIntegralOLTP.cat.Servicios s
            INNER JOIN ClinicaIntegralOLTP.cat.Especialidades e ON e.IdEspecialidad = s.IdEspecialidad
        ) AS src
        ON tgt.IdServicioOLTP = src.IdServicio
        WHEN MATCHED THEN UPDATE SET
            IdEspecialidadOLTP = src.IdEspecialidad,
            Codigo = src.Codigo,
            Nombre = src.Nombre,
            CodigoEspecialidad = src.CodigoEspecialidad,
            NombreEspecialidad = src.NombreEspecialidad
        WHEN NOT MATCHED THEN
            INSERT (IdServicioOLTP, IdEspecialidadOLTP, Codigo, Nombre, CodigoEspecialidad, NombreEspecialidad)
            VALUES (src.IdServicio, src.IdEspecialidad, src.Codigo, src.Nombre, src.CodigoEspecialidad, src.NombreEspecialidad);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.DimMedico AS tgt
        USING (
            SELECT m.IdMedico, u.NombreCompleto AS NombreMedico, m.IdEspecialidad, e.Nombre AS NombreEspecialidad
            FROM ClinicaIntegralOLTP.cat.Medicos m
            INNER JOIN ClinicaIntegralOLTP.seg.Usuarios u ON u.IdUsuario = m.IdUsuario
            INNER JOIN ClinicaIntegralOLTP.cat.Especialidades e ON e.IdEspecialidad = m.IdEspecialidad
        ) AS src
        ON tgt.IdMedicoOLTP = src.IdMedico
        WHEN MATCHED THEN UPDATE SET
            NombreMedico = src.NombreMedico,
            IdEspecialidadOLTP = src.IdEspecialidad,
            NombreEspecialidad = src.NombreEspecialidad
        WHEN NOT MATCHED THEN
            INSERT (IdMedicoOLTP, NombreMedico, IdEspecialidadOLTP, NombreEspecialidad)
            VALUES (src.IdMedico, src.NombreMedico, src.IdEspecialidad, src.NombreEspecialidad);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.DimPrioridadTurno AS tgt
        USING (
            SELECT IdPrioridad, Codigo, Nombre, OrdenPrioridad, EsEspecial
            FROM ClinicaIntegralOLTP.cat.PrioridadesTurno
        ) AS src
        ON tgt.IdPrioridadOLTP = src.IdPrioridad
        WHEN MATCHED THEN UPDATE SET
            Codigo = src.Codigo,
            Nombre = src.Nombre,
            OrdenPrioridad = src.OrdenPrioridad,
            EsEspecial = src.EsEspecial
        WHEN NOT MATCHED THEN
            INSERT (IdPrioridadOLTP, Codigo, Nombre, OrdenPrioridad, EsEspecial)
            VALUES (src.IdPrioridad, src.Codigo, src.Nombre, src.OrdenPrioridad, src.EsEspecial);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.DimPaciente AS tgt
        USING (
            SELECT IdPaciente, CodigoPaciente, Sexo, EsAdultoMayor, TieneDiscapacidad, EsEmbarazada
            FROM ClinicaIntegralOLTP.pac.Pacientes
        ) AS src
        ON tgt.IdPacienteOLTP = src.IdPaciente
        WHEN MATCHED THEN UPDATE SET
            CodigoPaciente = src.CodigoPaciente,
            Sexo = src.Sexo,
            EsAdultoMayor = src.EsAdultoMayor,
            TieneDiscapacidad = src.TieneDiscapacidad,
            EsEmbarazada = src.EsEmbarazada
        WHEN NOT MATCHED THEN
            INSERT (IdPacienteOLTP, CodigoPaciente, Sexo, EsAdultoMayor, TieneDiscapacidad, EsEmbarazada)
            VALUES (src.IdPaciente, src.CodigoPaciente, src.Sexo, src.EsAdultoMayor, src.TieneDiscapacidad, src.EsEmbarazada);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.DimMedicamento AS tgt
        USING (
            SELECT m.IdMedicamento, m.Codigo, m.Nombre, m.IdPrincipioActivo, pa.Nombre AS PrincipioActivo
            FROM ClinicaIntegralOLTP.cat.Medicamentos m
            INNER JOIN ClinicaIntegralOLTP.cat.PrincipiosActivos pa ON pa.IdPrincipioActivo = m.IdPrincipioActivo
        ) AS src
        ON tgt.IdMedicamentoOLTP = src.IdMedicamento
        WHEN MATCHED THEN UPDATE SET
            Codigo = src.Codigo,
            Nombre = src.Nombre,
            IdPrincipioActivoOLTP = src.IdPrincipioActivo,
            PrincipioActivo = src.PrincipioActivo
        WHEN NOT MATCHED THEN
            INSERT (IdMedicamentoOLTP, Codigo, Nombre, IdPrincipioActivoOLTP, PrincipioActivo)
            VALUES (src.IdMedicamento, src.Codigo, src.Nombre, src.IdPrincipioActivo, src.PrincipioActivo);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.DimDiagnostico AS tgt
        USING (
            SELECT IdDiagnostico, Codigo, Nombre
            FROM ClinicaIntegralOLTP.cat.Diagnosticos
        ) AS src
        ON tgt.IdDiagnosticoOLTP = src.IdDiagnostico
        WHEN MATCHED THEN UPDATE SET Codigo = src.Codigo, Nombre = src.Nombre
        WHEN NOT MATCHED THEN INSERT (IdDiagnosticoOLTP, Codigo, Nombre) VALUES (src.IdDiagnostico, src.Codigo, src.Nombre);
        SET @Filas += @@ROWCOUNT;

        INSERT INTO dbo.DimFecha (IdFecha, Fecha, Anio, Mes, Dia, Semana, Hora)
        SELECT DISTINCT
            CONVERT(INT, FORMAT(FechaBase, 'yyyyMMdd')),
            FechaBase,
            YEAR(FechaBase),
            MONTH(FechaBase),
            DAY(FechaBase),
            DATEPART(ISO_WEEK, FechaBase),
            NULL
        FROM (
            SELECT CAST(SolicitadaEn AS DATE) AS FechaBase FROM ClinicaIntegralOLTP.age.Citas
            UNION SELECT CAST(EmitidoEn AS DATE) FROM ClinicaIntegralOLTP.tur.Turnos
            UNION SELECT CAST(AbiertaEn AS DATE) FROM ClinicaIntegralOLTP.cli.ConsultasClinicas
            UNION SELECT CAST(EmitidaEn AS DATE) FROM ClinicaIntegralOLTP.rec.Recetas
            UNION SELECT CAST(SolicitadaEn AS DATE) FROM ClinicaIntegralOLTP.ord.OrdenesMedicas
            UNION SELECT CAST(SYSDATETIME() AS DATE)
        ) f
        WHERE FechaBase IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.DimFecha d WHERE d.Fecha = f.FechaBase);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.FactCitas AS tgt
        USING (
            SELECT
                c.IdCita AS IdCitaOLTP,
                CONVERT(INT, FORMAT(CAST(c.SolicitadaEn AS DATE), 'yyyyMMdd')) AS IdFecha,
                DATEPART(HOUR, c.SolicitadaEn) AS Hora,
                ds.IdSedeDW,
                dsv.IdServicioDW,
                dm.IdMedicoDW,
                dp.IdPacienteDW,
                c.Estado,
                c.Canal,
                c.SolicitadaEn,
                c.ConfirmadaEn,
                c.CanceladaEn,
                ca.SourceFechaCambio
            FROM ClinicaIntegralOLTP.age.Citas c
            INNER JOIN dbo.DimSede ds ON ds.IdSedeOLTP = c.IdSede
            INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioOLTP = c.IdServicio
            LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoOLTP = c.IdMedico
            LEFT JOIN dbo.DimPaciente dp ON dp.IdPacienteOLTP = c.IdPaciente
            OUTER APPLY (
                SELECT MAX(v.Fecha) AS SourceFechaCambio
                FROM (
                    SELECT c.SolicitadaEn AS Fecha
                    UNION ALL SELECT c.ConfirmadaEn
                    UNION ALL SELECT c.CanceladaEn
                    UNION ALL SELECT MAX(h.FechaCambio)
                    FROM ClinicaIntegralOLTP.age.HistorialEstadoCita h
                    WHERE h.IdCita = c.IdCita
                ) v
            ) ca
            WHERE ca.SourceFechaCambio >= @Desde
        ) AS src
        ON tgt.IdCitaOLTP = src.IdCitaOLTP
        WHEN MATCHED THEN UPDATE SET
            IdFecha = src.IdFecha,
            Hora = src.Hora,
            IdSedeDW = src.IdSedeDW,
            IdServicioDW = src.IdServicioDW,
            IdMedicoDW = src.IdMedicoDW,
            IdPacienteDW = src.IdPacienteDW,
            Estado = src.Estado,
            Canal = src.Canal,
            SolicitadaEn = src.SolicitadaEn,
            ConfirmadaEn = src.ConfirmadaEn,
            CanceladaEn = src.CanceladaEn,
            SourceFechaCambio = src.SourceFechaCambio
        WHEN NOT MATCHED THEN
            INSERT (IdCitaOLTP, IdFecha, Hora, IdSedeDW, IdServicioDW, IdMedicoDW, IdPacienteDW, Estado, Canal, CantidadCitas, SolicitadaEn, ConfirmadaEn, CanceladaEn, SourceFechaCambio)
            VALUES (src.IdCitaOLTP, src.IdFecha, src.Hora, src.IdSedeDW, src.IdServicioDW, src.IdMedicoDW, src.IdPacienteDW, src.Estado, src.Canal, 1, src.SolicitadaEn, src.ConfirmadaEn, src.CanceladaEn, src.SourceFechaCambio);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.FactAtenciones AS tgt
        USING (
            SELECT
                t.IdTurno AS IdTurnoOLTP,
                cc.IdConsulta AS IdConsultaOLTP,
                t.IdCita AS IdCitaOLTP,
                CONVERT(INT, FORMAT(CAST(t.EmitidoEn AS DATE), 'yyyyMMdd')) AS IdFecha,
                DATEPART(HOUR, t.EmitidoEn) AS Hora,
                ds.IdSedeDW,
                dsv.IdServicioDW,
                dm.IdMedicoDW,
                dpt.IdPrioridadDW,
                dp.IdPacienteDW,
                t.Estado AS EstadoTurno,
                cc.Estado AS EstadoConsulta,
                CASE WHEN t.LlamadoEn IS NULL THEN NULL ELSE DATEDIFF(MINUTE, t.EmitidoEn, t.LlamadoEn) END AS TiempoEsperaMin,
                CASE WHEN cc.AbiertaEn IS NULL OR cc.CerradaEn IS NULL THEN NULL ELSE DATEDIFF(MINUTE, cc.AbiertaEn, cc.CerradaEn) END AS TiempoAtencionMin,
                CASE WHEN t.LlamadoEn IS NULL THEN NULL WHEN DATEDIFF(MINUTE, t.EmitidoEn, t.LlamadoEn) <= 30 THEN 1 ELSE 0 END AS SlaCumplido,
                CASE WHEN t.Estado = 'NO_SHOW' THEN 1 ELSE 0 END AS NoShowFlag,
                ca.SourceFechaCambio
            FROM ClinicaIntegralOLTP.tur.Turnos t
            INNER JOIN dbo.DimSede ds ON ds.IdSedeOLTP = t.IdSede
            INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioOLTP = t.IdServicio
            LEFT JOIN ClinicaIntegralOLTP.cli.ConsultasClinicas cc ON cc.IdTurno = t.IdTurno
            LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoOLTP = cc.IdMedico
            LEFT JOIN dbo.DimPrioridadTurno dpt ON dpt.IdPrioridadOLTP = t.IdPrioridad
            LEFT JOIN dbo.DimPaciente dp ON dp.IdPacienteOLTP = t.IdPaciente
            OUTER APPLY (
                SELECT MAX(v.Fecha) AS SourceFechaCambio
                FROM (
                    SELECT t.EmitidoEn AS Fecha
                    UNION ALL SELECT t.LlamadoEn
                    UNION ALL SELECT t.EnAtencionEn
                    UNION ALL SELECT t.FinalizadoEn
                    UNION ALL SELECT t.NoShowEn
                    UNION ALL SELECT cc.AbiertaEn
                    UNION ALL SELECT cc.CerradaEn
                    UNION ALL SELECT MAX(h.FechaCambio)
                    FROM ClinicaIntegralOLTP.tur.HistorialEstadoTurno h
                    WHERE h.IdTurno = t.IdTurno
                ) v
            ) ca
            WHERE ca.SourceFechaCambio >= @Desde
        ) AS src
        ON tgt.IdTurnoOLTP = src.IdTurnoOLTP
        WHEN MATCHED THEN UPDATE SET
            IdConsultaOLTP = src.IdConsultaOLTP,
            IdCitaOLTP = src.IdCitaOLTP,
            IdFecha = src.IdFecha,
            Hora = src.Hora,
            IdSedeDW = src.IdSedeDW,
            IdServicioDW = src.IdServicioDW,
            IdMedicoDW = src.IdMedicoDW,
            IdPrioridadDW = src.IdPrioridadDW,
            IdPacienteDW = src.IdPacienteDW,
            EstadoTurno = src.EstadoTurno,
            EstadoConsulta = src.EstadoConsulta,
            TiempoEsperaMin = src.TiempoEsperaMin,
            TiempoAtencionMin = src.TiempoAtencionMin,
            SlaCumplido = src.SlaCumplido,
            NoShowFlag = src.NoShowFlag,
            SourceFechaCambio = src.SourceFechaCambio
        WHEN NOT MATCHED THEN
            INSERT (IdTurnoOLTP, IdConsultaOLTP, IdCitaOLTP, IdFecha, Hora, IdSedeDW, IdServicioDW, IdMedicoDW, IdPrioridadDW, IdPacienteDW, EstadoTurno, EstadoConsulta, TiempoEsperaMin, TiempoAtencionMin, SlaCumplido, NoShowFlag, CantidadAtenciones, SourceFechaCambio)
            VALUES (src.IdTurnoOLTP, src.IdConsultaOLTP, src.IdCitaOLTP, src.IdFecha, src.Hora, src.IdSedeDW, src.IdServicioDW, src.IdMedicoDW, src.IdPrioridadDW, src.IdPacienteDW, src.EstadoTurno, src.EstadoConsulta, src.TiempoEsperaMin, src.TiempoAtencionMin, src.SlaCumplido, src.NoShowFlag, 1, src.SourceFechaCambio);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.FactDiagnosticos AS tgt
        USING (
            SELECT
                dc.IdDiagnosticoConsulta AS IdDiagnosticoConsultaOLTP,
                cc.IdConsulta AS IdConsultaOLTP,
                CONVERT(INT, FORMAT(CAST(cc.AbiertaEn AS DATE), 'yyyyMMdd')) AS IdFecha,
                DATEPART(HOUR, cc.AbiertaEn) AS Hora,
                dsv.IdServicioDW,
                dm.IdMedicoDW,
                dp.IdPacienteDW,
                dd.IdDiagnosticoDW,
                dc.TipoDiagnostico,
                ISNULL(cc.CerradaEn, cc.AbiertaEn) AS SourceFechaCambio
            FROM ClinicaIntegralOLTP.cli.DiagnosticosConsulta dc
            INNER JOIN ClinicaIntegralOLTP.cli.ConsultasClinicas cc ON cc.IdConsulta = dc.IdConsulta
            INNER JOIN ClinicaIntegralOLTP.tur.Turnos t ON t.IdTurno = cc.IdTurno
            INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioOLTP = t.IdServicio
            LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoOLTP = cc.IdMedico
            LEFT JOIN dbo.DimPaciente dp ON dp.IdPacienteOLTP = cc.IdPaciente
            INNER JOIN dbo.DimDiagnostico dd ON dd.IdDiagnosticoOLTP = dc.IdDiagnostico
            WHERE ISNULL(cc.CerradaEn, cc.AbiertaEn) >= @Desde
        ) AS src
        ON tgt.IdDiagnosticoConsultaOLTP = src.IdDiagnosticoConsultaOLTP
        WHEN MATCHED THEN UPDATE SET
            IdConsultaOLTP = src.IdConsultaOLTP,
            IdFecha = src.IdFecha,
            Hora = src.Hora,
            IdServicioDW = src.IdServicioDW,
            IdMedicoDW = src.IdMedicoDW,
            IdPacienteDW = src.IdPacienteDW,
            IdDiagnosticoDW = src.IdDiagnosticoDW,
            TipoDiagnostico = src.TipoDiagnostico,
            SourceFechaCambio = src.SourceFechaCambio
        WHEN NOT MATCHED THEN
            INSERT (IdDiagnosticoConsultaOLTP, IdConsultaOLTP, IdFecha, Hora, IdServicioDW, IdMedicoDW, IdPacienteDW, IdDiagnosticoDW, TipoDiagnostico, CantidadDiagnosticos, SourceFechaCambio)
            VALUES (src.IdDiagnosticoConsultaOLTP, src.IdConsultaOLTP, src.IdFecha, src.Hora, src.IdServicioDW, src.IdMedicoDW, src.IdPacienteDW, src.IdDiagnosticoDW, src.TipoDiagnostico, 1, src.SourceFechaCambio);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.FactRecetas AS tgt
        USING (
            SELECT
                dr.IdDetalleReceta AS IdDetalleRecetaOLTP,
                r.IdReceta AS IdRecetaOLTP,
                CONVERT(INT, FORMAT(CAST(r.EmitidaEn AS DATE), 'yyyyMMdd')) AS IdFecha,
                DATEPART(HOUR, r.EmitidaEn) AS Hora,
                dsv.IdServicioDW,
                dm.IdMedicoDW,
                dp.IdPacienteDW,
                dmed.IdMedicamentoDW,
                r.EmitidaEn AS SourceFechaCambio
            FROM ClinicaIntegralOLTP.rec.DetalleReceta dr
            INNER JOIN ClinicaIntegralOLTP.rec.Recetas r ON r.IdReceta = dr.IdReceta
            INNER JOIN ClinicaIntegralOLTP.cli.ConsultasClinicas cc ON cc.IdConsulta = r.IdConsulta
            INNER JOIN ClinicaIntegralOLTP.tur.Turnos t ON t.IdTurno = cc.IdTurno
            INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioOLTP = t.IdServicio
            LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoOLTP = r.IdMedico
            LEFT JOIN dbo.DimPaciente dp ON dp.IdPacienteOLTP = r.IdPaciente
            INNER JOIN dbo.DimMedicamento dmed ON dmed.IdMedicamentoOLTP = dr.IdMedicamento
            WHERE r.EmitidaEn >= @Desde
        ) AS src
        ON tgt.IdDetalleRecetaOLTP = src.IdDetalleRecetaOLTP
        WHEN MATCHED THEN UPDATE SET
            IdRecetaOLTP = src.IdRecetaOLTP,
            IdFecha = src.IdFecha,
            Hora = src.Hora,
            IdServicioDW = src.IdServicioDW,
            IdMedicoDW = src.IdMedicoDW,
            IdPacienteDW = src.IdPacienteDW,
            IdMedicamentoDW = src.IdMedicamentoDW,
            SourceFechaCambio = src.SourceFechaCambio
        WHEN NOT MATCHED THEN
            INSERT (IdDetalleRecetaOLTP, IdRecetaOLTP, IdFecha, Hora, IdServicioDW, IdMedicoDW, IdPacienteDW, IdMedicamentoDW, CantidadRecetas, CantidadMedicamentos, SourceFechaCambio)
            VALUES (src.IdDetalleRecetaOLTP, src.IdRecetaOLTP, src.IdFecha, src.Hora, src.IdServicioDW, src.IdMedicoDW, src.IdPacienteDW, src.IdMedicamentoDW, 1, 1, src.SourceFechaCambio);
        SET @Filas += @@ROWCOUNT;

        MERGE dbo.FactOrdenes AS tgt
        USING (
            SELECT
                o.IdOrden AS IdOrdenOLTP,
                CONVERT(INT, FORMAT(CAST(o.SolicitadaEn AS DATE), 'yyyyMMdd')) AS IdFecha,
                DATEPART(HOUR, o.SolicitadaEn) AS Hora,
                dsv.IdServicioDW,
                dm.IdMedicoDW,
                dp.IdPacienteDW,
                o.IdTipoOrden AS IdTipoOrdenOLTP,
                tor.Nombre AS TipoOrden,
                o.Estado,
                ca.SourceFechaCambio
            FROM ClinicaIntegralOLTP.ord.OrdenesMedicas o
            INNER JOIN ClinicaIntegralOLTP.cli.ConsultasClinicas cc ON cc.IdConsulta = o.IdConsulta
            INNER JOIN ClinicaIntegralOLTP.tur.Turnos t ON t.IdTurno = cc.IdTurno
            INNER JOIN ClinicaIntegralOLTP.cat.TiposOrden tor ON tor.IdTipoOrden = o.IdTipoOrden
            INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioOLTP = t.IdServicio
            LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoOLTP = o.IdMedico
            LEFT JOIN dbo.DimPaciente dp ON dp.IdPacienteOLTP = o.IdPaciente
            OUTER APPLY (
                SELECT MAX(v.Fecha) AS SourceFechaCambio
                FROM (
                    SELECT o.SolicitadaEn AS Fecha
                    UNION ALL SELECT MAX(h.FechaCambio)
                    FROM ClinicaIntegralOLTP.ord.HistorialEstadoOrden h
                    WHERE h.IdOrden = o.IdOrden
                ) v
            ) ca
            WHERE ca.SourceFechaCambio >= @Desde
        ) AS src
        ON tgt.IdOrdenOLTP = src.IdOrdenOLTP
        WHEN MATCHED THEN UPDATE SET
            IdFecha = src.IdFecha,
            Hora = src.Hora,
            IdServicioDW = src.IdServicioDW,
            IdMedicoDW = src.IdMedicoDW,
            IdPacienteDW = src.IdPacienteDW,
            IdTipoOrdenOLTP = src.IdTipoOrdenOLTP,
            TipoOrden = src.TipoOrden,
            Estado = src.Estado,
            SourceFechaCambio = src.SourceFechaCambio
        WHEN NOT MATCHED THEN
            INSERT (IdOrdenOLTP, IdFecha, Hora, IdServicioDW, IdMedicoDW, IdPacienteDW, IdTipoOrdenOLTP, TipoOrden, CantidadOrdenes, Estado, SourceFechaCambio)
            VALUES (src.IdOrdenOLTP, src.IdFecha, src.Hora, src.IdServicioDW, src.IdMedicoDW, src.IdPacienteDW, src.IdTipoOrdenOLTP, src.TipoOrden, 1, src.Estado, src.SourceFechaCambio);
        SET @Filas += @@ROWCOUNT;

        EXEC dbo.sp_RefrescarCubosSemana7;

        UPDATE dbo.ControlEtl
        SET UltimoWatermark = @Hasta,
            UltimaEjecucion = SYSDATETIME(),
            Estado = 'OK',
            FilasAfectadas = @Filas,
            Mensaje = 'Carga incremental completada'
        WHERE Proceso = @Proceso;

        UPDATE dbo.LogEtl
        SET Fin = SYSDATETIME(),
            Estado = 'OK',
            FilasAfectadas = @Filas,
            Mensaje = 'Carga incremental completada'
        WHERE IdLogEtl = @IdLog;
    END TRY
    BEGIN CATCH
        UPDATE dbo.ControlEtl
        SET UltimaEjecucion = SYSDATETIME(),
            Estado = 'ERROR',
            FilasAfectadas = @Filas,
            Mensaje = ERROR_MESSAGE()
        WHERE Proceso = @Proceso;

        UPDATE dbo.LogEtl
        SET Fin = SYSDATETIME(),
            Estado = 'ERROR',
            FilasAfectadas = @Filas,
            Mensaje = ERROR_MESSAGE()
        WHERE IdLogEtl = @IdLog;

        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RefrescarCubosSemana7
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE dbo.CuboAtencionesDiaSedeEspecialidad;
    INSERT INTO dbo.CuboAtencionesDiaSedeEspecialidad (Fecha, Sede, Servicio, Especialidad, Atenciones, EsperaPromedioMin, SlaPorcentaje)
    SELECT
        df.Fecha,
        ds.Nombre,
        dsv.Nombre,
        dsv.NombreEspecialidad,
        COUNT(1) AS Atenciones,
        AVG(CONVERT(DECIMAL(10,2), fa.TiempoEsperaMin)) AS EsperaPromedioMin,
        AVG(CASE WHEN fa.SlaCumplido IS NULL THEN NULL ELSE CONVERT(DECIMAL(10,2), fa.SlaCumplido) END) * 100 AS SlaPorcentaje
    FROM dbo.FactAtenciones fa
    INNER JOIN dbo.DimFecha df ON df.IdFecha = fa.IdFecha
    INNER JOIN dbo.DimSede ds ON ds.IdSedeDW = fa.IdSedeDW
    INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioDW = fa.IdServicioDW
    WHERE fa.IdConsultaOLTP IS NOT NULL
    GROUP BY df.Fecha, ds.Nombre, dsv.Nombre, dsv.NombreEspecialidad;

    TRUNCATE TABLE dbo.CuboEsperaHoraSede;
    INSERT INTO dbo.CuboEsperaHoraSede (Fecha, Hora, Sede, EsperaPromedioMin)
    SELECT
        df.Fecha,
        ISNULL(fa.Hora, 0),
        ds.Nombre,
        AVG(CONVERT(DECIMAL(10,2), fa.TiempoEsperaMin)) AS EsperaPromedioMin
    FROM dbo.FactAtenciones fa
    INNER JOIN dbo.DimFecha df ON df.IdFecha = fa.IdFecha
    INNER JOIN dbo.DimSede ds ON ds.IdSedeDW = fa.IdSedeDW
    WHERE fa.TiempoEsperaMin IS NOT NULL
    GROUP BY df.Fecha, ISNULL(fa.Hora, 0), ds.Nombre;

    TRUNCATE TABLE dbo.CuboPrioridadesSemanaSede;
    INSERT INTO dbo.CuboPrioridadesSemanaSede (Anio, Semana, Sede, Prioridad, Cantidad, Porcentaje)
    SELECT
        x.Anio,
        x.Semana,
        x.Sede,
        x.Prioridad,
        x.Cantidad,
        CONVERT(DECIMAL(10,2), x.Cantidad * 100.0 / NULLIF(SUM(x.Cantidad) OVER (PARTITION BY x.Anio, x.Semana, x.Sede), 0)) AS Porcentaje
    FROM (
        SELECT
            df.Anio,
            df.Semana,
            ds.Nombre AS Sede,
            ISNULL(dp.Nombre, 'Sin prioridad') AS Prioridad,
            COUNT(1) AS Cantidad
        FROM dbo.FactAtenciones fa
        INNER JOIN dbo.DimFecha df ON df.IdFecha = fa.IdFecha
        INNER JOIN dbo.DimSede ds ON ds.IdSedeDW = fa.IdSedeDW
        LEFT JOIN dbo.DimPrioridadTurno dp ON dp.IdPrioridadDW = fa.IdPrioridadDW
        GROUP BY df.Anio, df.Semana, ds.Nombre, ISNULL(dp.Nombre, 'Sin prioridad')
    ) x;

    TRUNCATE TABLE dbo.CuboRecetasMesEspecialidad;
    INSERT INTO dbo.CuboRecetasMesEspecialidad (Anio, Mes, Servicio, Especialidad, Medicamento, CantidadRecetas)
    SELECT
        df.Anio,
        df.Mes,
        dsv.Nombre,
        dsv.NombreEspecialidad,
        dm.Nombre,
        COUNT(1) AS CantidadRecetas
    FROM dbo.FactRecetas fr
    INNER JOIN dbo.DimFecha df ON df.IdFecha = fr.IdFecha
    INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioDW = fr.IdServicioDW
    INNER JOIN dbo.DimMedicamento dm ON dm.IdMedicamentoDW = fr.IdMedicamentoDW
    GROUP BY df.Anio, df.Mes, dsv.Nombre, dsv.NombreEspecialidad, dm.Nombre;
END;
GO

/* =========================
   VISTAS / DATASETS METABASE
   ========================= */

CREATE OR ALTER VIEW dbo.vw_Metabase_EsperaPromedioSedeHora AS
SELECT Fecha, Hora, Sede, EsperaPromedioMin
FROM dbo.CuboEsperaHoraSede;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_SlaMedicoEspecialidad AS
SELECT
    dm.NombreMedico,
    dsv.NombreEspecialidad AS Especialidad,
    COUNT(1) AS Atenciones,
    AVG(CASE WHEN fa.SlaCumplido IS NULL THEN NULL ELSE CONVERT(DECIMAL(10,2), fa.SlaCumplido) END) * 100 AS SlaPorcentaje
FROM dbo.FactAtenciones fa
LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoDW = fa.IdMedicoDW
INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioDW = fa.IdServicioDW
WHERE fa.IdConsultaOLTP IS NOT NULL
GROUP BY dm.NombreMedico, dsv.NombreEspecialidad;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_NoShowDiaHoraSede AS
SELECT
    df.Fecha,
    fa.Hora,
    ds.Nombre AS Sede,
    COUNT(1) AS NoShows
FROM dbo.FactAtenciones fa
INNER JOIN dbo.DimFecha df ON df.IdFecha = fa.IdFecha
INNER JOIN dbo.DimSede ds ON ds.IdSedeDW = fa.IdSedeDW
WHERE fa.NoShowFlag = 1
GROUP BY df.Fecha, fa.Hora, ds.Nombre;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_TopDiagnosticosMes AS
SELECT
    df.Anio,
    df.Mes,
    dd.Codigo,
    dd.Nombre AS Diagnostico,
    SUM(fd.CantidadDiagnosticos) AS Cantidad
FROM dbo.FactDiagnosticos fd
INNER JOIN dbo.DimFecha df ON df.IdFecha = fd.IdFecha
INNER JOIN dbo.DimDiagnostico dd ON dd.IdDiagnosticoDW = fd.IdDiagnosticoDW
GROUP BY df.Anio, df.Mes, dd.Codigo, dd.Nombre;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_TopMedicamentosEspecialidad AS
SELECT
    cr.Anio,
    cr.Mes,
    cr.Especialidad,
    cr.Medicamento,
    SUM(cr.CantidadRecetas) AS Cantidad
FROM dbo.CuboRecetasMesEspecialidad cr
GROUP BY cr.Anio, cr.Mes, cr.Especialidad, cr.Medicamento;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_DemandaCitasVsAtendidas AS
SELECT
    df.Fecha,
    ds.Nombre AS Sede,
    dsv.Nombre AS Servicio,
    SUM(fc.CantidadCitas) AS CitasSolicitadas,
    SUM(CASE WHEN fc.Estado = 'CONFIRMADA' THEN 1 ELSE 0 END) AS CitasConfirmadas,
    ISNULL((
        SELECT COUNT(1)
        FROM dbo.FactAtenciones fa
        WHERE fa.IdFecha = fc.IdFecha
          AND fa.IdSedeDW = fc.IdSedeDW
          AND fa.IdServicioDW = fc.IdServicioDW
          AND fa.IdConsultaOLTP IS NOT NULL
    ), 0) AS Atenciones
FROM dbo.FactCitas fc
INNER JOIN dbo.DimFecha df ON df.IdFecha = fc.IdFecha
INNER JOIN dbo.DimSede ds ON ds.IdSedeDW = fc.IdSedeDW
INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioDW = fc.IdServicioDW
GROUP BY df.Fecha, ds.Nombre, dsv.Nombre, fc.IdFecha, fc.IdSedeDW, fc.IdServicioDW;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_ProductividadPacientesHoraMedico AS
SELECT
    df.Fecha,
    fa.Hora,
    dm.NombreMedico,
    COUNT(1) AS PacientesAtendidos
FROM dbo.FactAtenciones fa
INNER JOIN dbo.DimFecha df ON df.IdFecha = fa.IdFecha
LEFT JOIN dbo.DimMedico dm ON dm.IdMedicoDW = fa.IdMedicoDW
WHERE fa.IdConsultaOLTP IS NOT NULL
GROUP BY df.Fecha, fa.Hora, dm.NombreMedico;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_PrioridadesFairness AS
SELECT Anio, Semana, Sede, Prioridad, Cantidad, Porcentaje
FROM dbo.CuboPrioridadesSemanaSede;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_BacklogTurnosServicio AS
SELECT
    dsv.Nombre AS Servicio,
    dsv.NombreEspecialidad AS Especialidad,
    ds.Nombre AS Sede,
    fa.EstadoTurno,
    COUNT(1) AS Turnos
FROM dbo.FactAtenciones fa
INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioDW = fa.IdServicioDW
INNER JOIN dbo.DimSede ds ON ds.IdSedeDW = fa.IdSedeDW
WHERE fa.EstadoTurno IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
GROUP BY dsv.Nombre, dsv.NombreEspecialidad, ds.Nombre, fa.EstadoTurno;
GO

CREATE OR ALTER VIEW dbo.vw_Metabase_TiemposAtencionServicio AS
SELECT
    dsv.Nombre AS Servicio,
    dsv.NombreEspecialidad AS Especialidad,
    AVG(CONVERT(DECIMAL(10,2), fa.TiempoAtencionMin)) AS TiempoAtencionPromedioMin,
    COUNT(1) AS Atenciones
FROM dbo.FactAtenciones fa
INNER JOIN dbo.DimServicio dsv ON dsv.IdServicioDW = fa.IdServicioDW
WHERE fa.TiempoAtencionMin IS NOT NULL
GROUP BY dsv.Nombre, dsv.NombreEspecialidad;
GO

CREATE OR ALTER VIEW dbo.CubeAtenciones_Dia_Sede_Especialidad AS
SELECT Fecha, Sede, Servicio, Especialidad, Atenciones, EsperaPromedioMin, SlaPorcentaje
FROM dbo.CuboAtencionesDiaSedeEspecialidad;
GO

CREATE OR ALTER VIEW dbo.CubeEspera_Hora_Sede AS
SELECT Fecha, Hora, Sede, EsperaPromedioMin
FROM dbo.CuboEsperaHoraSede;
GO

CREATE OR ALTER VIEW dbo.CubePrioridades_Semana_Sede AS
SELECT Anio, Semana, Sede, Prioridad, Cantidad, Porcentaje
FROM dbo.CuboPrioridadesSemanaSede;
GO

CREATE OR ALTER VIEW dbo.CubeRecetas_Mes_Especialidad AS
SELECT Anio, Mes, Servicio, Especialidad, Medicamento, CantidadRecetas
FROM dbo.CuboRecetasMesEspecialidad;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_FactAtenciones_FechaSedeServicio' AND object_id = OBJECT_ID('dbo.FactAtenciones'))
    CREATE INDEX IX_FactAtenciones_FechaSedeServicio ON dbo.FactAtenciones (IdFecha, IdSedeDW, IdServicioDW, EstadoTurno);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_FactCitas_FechaSedeServicio' AND object_id = OBJECT_ID('dbo.FactCitas'))
    CREATE INDEX IX_FactCitas_FechaSedeServicio ON dbo.FactCitas (IdFecha, IdSedeDW, IdServicioDW, Estado);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_FactRecetas_FechaServicioMedicamento' AND object_id = OBJECT_ID('dbo.FactRecetas'))
    CREATE INDEX IX_FactRecetas_FechaServicioMedicamento ON dbo.FactRecetas (IdFecha, IdServicioDW, IdMedicamentoDW);
GO

-- Carga inicial opcional. Para despliegues controlados se puede comentar y ejecutar manualmente.
EXEC dbo.sp_EtlClinicaIntegral_Incremental @VentanaReprocesoMinutos = 10, @ForzarFull = 1;
GO
