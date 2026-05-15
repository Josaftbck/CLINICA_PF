
/*
    CLINICA INTEGRAL - SQL SERVER
    Esquema base OLTP + base DW
    Diseñado para desarrollo local y trabajo con API + Stored Procedures
*/

IF DB_ID('ClinicaIntegralOLTP') IS NULL
    CREATE DATABASE ClinicaIntegralOLTP;
GO

IF DB_ID('ClinicaIntegralDW') IS NULL
    CREATE DATABASE ClinicaIntegralDW;
GO

USE ClinicaIntegralOLTP;
GO

/* =========================
   ESQUEMAS
   ========================= */
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'seg') EXEC('CREATE SCHEMA seg');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'pac') EXEC('CREATE SCHEMA pac');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'cat') EXEC('CREATE SCHEMA cat');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'age') EXEC('CREATE SCHEMA age');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'tur') EXEC('CREATE SCHEMA tur');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'cli') EXEC('CREATE SCHEMA cli');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'rec') EXEC('CREATE SCHEMA rec');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'ord') EXEC('CREATE SCHEMA ord');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'aud') EXEC('CREATE SCHEMA aud');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'cfg') EXEC('CREATE SCHEMA cfg');
GO
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'tec') EXEC('CREATE SCHEMA tec');
GO

/* =========================
   SEGURIDAD
   ========================= */
CREATE TABLE seg.Roles (
    IdRol INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(50) NOT NULL UNIQUE,
    Nombre NVARCHAR(100) NOT NULL,
    Descripcion NVARCHAR(250) NULL,
    Activo BIT NOT NULL DEFAULT 1,
    FechaCreacion DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);
GO

CREATE TABLE seg.Permisos (
    IdPermiso INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(80) NOT NULL UNIQUE,
    Nombre NVARCHAR(120) NOT NULL,
    Modulo NVARCHAR(80) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE seg.RolPermiso (
    IdRolPermiso BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdRol INT NOT NULL,
    IdPermiso INT NOT NULL,
    CONSTRAINT FK_RolPermiso_Rol FOREIGN KEY (IdRol) REFERENCES seg.Roles(IdRol),
    CONSTRAINT FK_RolPermiso_Permiso FOREIGN KEY (IdPermiso) REFERENCES seg.Permisos(IdPermiso),
    CONSTRAINT UQ_RolPermiso UNIQUE (IdRol, IdPermiso)
);
GO

CREATE TABLE seg.Usuarios (
    IdUsuario BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdRol INT NOT NULL,
    Usuario NVARCHAR(60) NOT NULL UNIQUE,
    HashPassword NVARCHAR(255) NOT NULL,
    NombreCompleto NVARCHAR(150) NOT NULL,
    Correo NVARCHAR(150) NULL,
    Telefono NVARCHAR(30) NULL,
    Activo BIT NOT NULL DEFAULT 1,
    FechaCreacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_Usuarios_Roles FOREIGN KEY (IdRol) REFERENCES seg.Roles(IdRol)
);
GO

CREATE TABLE seg.SesionesUsuario (
    IdSesion BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdUsuario BIGINT NOT NULL,
    JtiToken NVARCHAR(120) NOT NULL,
    IpAddress NVARCHAR(50) NULL,
    UserAgent NVARCHAR(300) NULL,
    EmitidoEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    ExpiraEn DATETIME2 NOT NULL,
    RevocadoEn DATETIME2 NULL,
    CONSTRAINT FK_SesionesUsuario_Usuarios FOREIGN KEY (IdUsuario) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT UQ_SesionesUsuario_JTI UNIQUE (JtiToken)
);
GO

/* =========================
   PACIENTES
   ========================= */
CREATE TABLE pac.Pacientes (
    IdPaciente BIGINT IDENTITY(1,1) PRIMARY KEY,
    CodigoPaciente NVARCHAR(30) NOT NULL UNIQUE,
    DPIoDocumento NVARCHAR(30) NULL,
    Nombres NVARCHAR(100) NOT NULL,
    Apellidos NVARCHAR(100) NOT NULL,
    FechaNacimiento DATE NOT NULL,
    Sexo CHAR(1) NOT NULL CHECK (Sexo IN ('M','F','O')),
    Telefono NVARCHAR(30) NULL,
    Correo NVARCHAR(150) NULL,
    Direccion NVARCHAR(250) NULL,
    EsEmbarazada BIT NOT NULL DEFAULT 0,
    TieneDiscapacidad BIT NOT NULL DEFAULT 0,
    EsAdultoMayor BIT NOT NULL DEFAULT 0,
    Activo BIT NOT NULL DEFAULT 1,
    FechaCreacion DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);
GO

CREATE TABLE pac.ContactosPaciente (
    IdContacto BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdPaciente BIGINT NOT NULL,
    NombreContacto NVARCHAR(120) NOT NULL,
    Parentesco NVARCHAR(80) NULL,
    Telefono NVARCHAR(30) NULL,
    Correo NVARCHAR(150) NULL,
    CONSTRAINT FK_ContactosPaciente_Pacientes FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente)
);
GO

/* =========================
   CATALOGOS CLINICOS
   ========================= */
CREATE TABLE cat.Sedes (
    IdSede INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(120) NOT NULL,
    Direccion NVARCHAR(250) NULL,
    Telefono NVARCHAR(30) NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE cat.Especialidades (
    IdEspecialidad INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(120) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE cat.Servicios (
    IdServicio INT IDENTITY(1,1) PRIMARY KEY,
    IdEspecialidad INT NOT NULL,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(120) NOT NULL,
    MinutosSlot INT NOT NULL CHECK (MinutosSlot IN (10,15,20)),
    CapacidadDefault INT NOT NULL CHECK (CapacidadDefault >= 1),
    RequiereConfirmacion BIT NOT NULL DEFAULT 1,
    Activo BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Servicios_Especialidades FOREIGN KEY (IdEspecialidad) REFERENCES cat.Especialidades(IdEspecialidad)
);
GO

CREATE TABLE cat.Medicos (
    IdMedico BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdUsuario BIGINT NOT NULL,
    IdEspecialidad INT NOT NULL,
    NumeroColegiado NVARCHAR(50) NOT NULL UNIQUE,
    Activo BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Medicos_Usuarios FOREIGN KEY (IdUsuario) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT FK_Medicos_Especialidades FOREIGN KEY (IdEspecialidad) REFERENCES cat.Especialidades(IdEspecialidad)
);
GO

CREATE TABLE cat.Estaciones (
    IdEstacion INT IDENTITY(1,1) PRIMARY KEY,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    Nombre NVARCHAR(120) NOT NULL,
    Tipo NVARCHAR(50) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Estaciones_Sedes FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_Estaciones_Servicios FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio)
);
GO

CREATE TABLE cat.PrioridadesTurno (
    IdPrioridad INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(80) NOT NULL,
    OrdenPrioridad INT NOT NULL,
    EsEspecial BIT NOT NULL DEFAULT 0,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE cat.TiposOrden (
    IdTipoOrden INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(80) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE cat.PrincipiosActivos (
    IdPrincipioActivo INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(120) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE cat.Medicamentos (
    IdMedicamento INT IDENTITY(1,1) PRIMARY KEY,
    IdPrincipioActivo INT NOT NULL,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(120) NOT NULL,
    Presentacion NVARCHAR(120) NULL,
    Activo BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Medicamentos_Principios FOREIGN KEY (IdPrincipioActivo) REFERENCES cat.PrincipiosActivos(IdPrincipioActivo)
);
GO

CREATE TABLE cat.Diagnosticos (
    IdDiagnostico INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(200) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

CREATE TABLE cfg.ParametrosSistema (
    IdParametro INT IDENTITY(1,1) PRIMARY KEY,
    Codigo NVARCHAR(80) NOT NULL UNIQUE,
    Valor NVARCHAR(200) NOT NULL,
    TipoDato NVARCHAR(30) NOT NULL,
    Descripcion NVARCHAR(250) NULL,
    Activo BIT NOT NULL DEFAULT 1
);
GO

/* =========================
   ALERGIAS
   ========================= */
CREATE TABLE pac.AlergiasPaciente (
    IdAlergiaPaciente BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdPaciente BIGINT NOT NULL,
    IdMedicamento INT NULL,
    IdPrincipioActivo INT NULL,
    Severidad NVARCHAR(50) NULL,
    Notas NVARCHAR(250) NULL,
    RegistradoPor BIGINT NULL,
    FechaRegistro DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_AlergiasPaciente_Paciente FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente),
    CONSTRAINT FK_AlergiasPaciente_Medicamento FOREIGN KEY (IdMedicamento) REFERENCES cat.Medicamentos(IdMedicamento),
    CONSTRAINT FK_AlergiasPaciente_Principio FOREIGN KEY (IdPrincipioActivo) REFERENCES cat.PrincipiosActivos(IdPrincipioActivo),
    CONSTRAINT FK_AlergiasPaciente_Usuario FOREIGN KEY (RegistradoPor) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT CK_AlergiasPaciente_Referencia CHECK (
        (IdMedicamento IS NOT NULL AND IdPrincipioActivo IS NULL) OR
        (IdMedicamento IS NULL AND IdPrincipioActivo IS NOT NULL)
    )
);
GO

/* =========================
   AGENDA Y CITAS
   ========================= */
CREATE TABLE age.HorariosMedico (
    IdHorario BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdMedico BIGINT NOT NULL,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    DiaSemana TINYINT NOT NULL CHECK (DiaSemana BETWEEN 1 AND 7),
    HoraInicio TIME NOT NULL,
    HoraFin TIME NOT NULL,
    MinutosSlot INT NOT NULL CHECK (MinutosSlot IN (10,15,20)),
    CapacidadPorSlot INT NOT NULL CHECK (CapacidadPorSlot >= 1),
    VigenteDesde DATE NOT NULL,
    VigenteHasta DATE NULL,
    Activo BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_HorariosMedico_Medicos FOREIGN KEY (IdMedico) REFERENCES cat.Medicos(IdMedico),
    CONSTRAINT FK_HorariosMedico_Sedes FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_HorariosMedico_Servicios FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio)
);
GO

CREATE TABLE age.SlotsCita (
    IdSlot BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    IdMedico BIGINT NULL,
    IdEstacion INT NULL,
    InicioSlot DATETIME2 NOT NULL,
    FinSlot DATETIME2 NOT NULL,
    Capacidad INT NOT NULL CHECK (Capacidad >= 1),
    ConteoReservado INT NOT NULL DEFAULT 0 CHECK (ConteoReservado >= 0),
    ConteoConfirmado INT NOT NULL DEFAULT 0 CHECK (ConteoConfirmado >= 0),
    Estado NVARCHAR(30) NOT NULL DEFAULT 'DISPONIBLE',
    CONSTRAINT FK_SlotsCita_Sedes FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_SlotsCita_Servicios FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio),
    CONSTRAINT FK_SlotsCita_Medicos FOREIGN KEY (IdMedico) REFERENCES cat.Medicos(IdMedico),
    CONSTRAINT FK_SlotsCita_Estaciones FOREIGN KEY (IdEstacion) REFERENCES cat.Estaciones(IdEstacion),
    CONSTRAINT CK_SlotsCita_Fechas CHECK (FinSlot > InicioSlot)
);
GO

CREATE UNIQUE INDEX UX_SlotsCita_Unico
ON age.SlotsCita (IdSede, IdServicio, IdMedico, InicioSlot);
GO

CREATE TABLE age.Citas (
    IdCita BIGINT IDENTITY(1,1) PRIMARY KEY,
    CodigoCita NVARCHAR(40) NOT NULL UNIQUE,
    IdPaciente BIGINT NOT NULL,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    IdEspecialidad INT NOT NULL,
    IdMedico BIGINT NULL,
    IdSlot BIGINT NOT NULL,
    Estado NVARCHAR(30) NOT NULL CHECK (Estado IN ('SOLICITADA','PENDIENTE','CONFIRMADA','CANCELADA','REPROGRAMADA','ATENDIDA','NO_SHOW','EXPIRADA')),
    SolicitadaEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    ConfirmadaEn DATETIME2 NULL,
    CanceladaEn DATETIME2 NULL,
    ExpiraEn DATETIME2 NULL,
    Canal NVARCHAR(30) NOT NULL DEFAULT 'WEB',
    IdCitaOrigen BIGINT NULL,
    Motivo NVARCHAR(250) NULL,
    CreadaPor BIGINT NULL,
    IdempotencyKey UNIQUEIDENTIFIER NULL,
    CONSTRAINT FK_Citas_Pacientes FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente),
    CONSTRAINT FK_Citas_Sedes FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_Citas_Servicios FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio),
    CONSTRAINT FK_Citas_Especialidades FOREIGN KEY (IdEspecialidad) REFERENCES cat.Especialidades(IdEspecialidad),
    CONSTRAINT FK_Citas_Medicos FOREIGN KEY (IdMedico) REFERENCES cat.Medicos(IdMedico),
    CONSTRAINT FK_Citas_Slots FOREIGN KEY (IdSlot) REFERENCES age.SlotsCita(IdSlot),
    CONSTRAINT FK_Citas_CitaOrigen FOREIGN KEY (IdCitaOrigen) REFERENCES age.Citas(IdCita),
    CONSTRAINT FK_Citas_Usuarios FOREIGN KEY (CreadaPor) REFERENCES seg.Usuarios(IdUsuario)
);
GO

CREATE UNIQUE INDEX UX_Citas_IdempotencyKey
ON age.Citas (IdempotencyKey)
WHERE IdempotencyKey IS NOT NULL;
GO

CREATE INDEX IX_Citas_PacienteEstadoServicio
ON age.Citas (IdPaciente, Estado, IdServicio);
GO

CREATE INDEX IX_Citas_SlotEstado
ON age.Citas (IdSlot, Estado);
GO

CREATE TABLE age.HistorialEstadoCita (
    IdHistorial BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdCita BIGINT NOT NULL,
    EstadoAnterior NVARCHAR(30) NULL,
    EstadoNuevo NVARCHAR(30) NOT NULL,
    CambiadoPor BIGINT NULL,
    FechaCambio DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Notas NVARCHAR(250) NULL,
    CONSTRAINT FK_HistorialEstadoCita_Citas FOREIGN KEY (IdCita) REFERENCES age.Citas(IdCita),
    CONSTRAINT FK_HistorialEstadoCita_Usuarios FOREIGN KEY (CambiadoPor) REFERENCES seg.Usuarios(IdUsuario)
);
GO

/* =========================
   TURNOS Y COLAS
   ========================= */
CREATE TABLE tur.CuotaTurnoEspecial (
    IdCuota BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    FechaCuota DATE NOT NULL,
    MaximoEspeciales INT NOT NULL CHECK (MaximoEspeciales >= 0),
    UsadosEspeciales INT NOT NULL DEFAULT 0 CHECK (UsadosEspeciales >= 0),
    CONSTRAINT FK_CuotaTurnoEspecial_Sede FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_CuotaTurnoEspecial_Servicio FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio),
    CONSTRAINT UQ_CuotaTurnoEspecial UNIQUE (IdSede, IdServicio, FechaCuota)
);
GO

CREATE TABLE tur.ContadoresFairnessCola (
    IdContador BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    IdEstacion INT NULL,
    FechaTrabajo DATE NOT NULL,
    ConteoPrioritarios INT NOT NULL DEFAULT 0,
    ConteoNormales INT NOT NULL DEFAULT 0,
    UltimoReset DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_ContadoresFairnessCola_Sede FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_ContadoresFairnessCola_Servicio FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio),
    CONSTRAINT FK_ContadoresFairnessCola_Estacion FOREIGN KEY (IdEstacion) REFERENCES cat.Estaciones(IdEstacion),
    CONSTRAINT UQ_ContadoresFairnessCola UNIQUE (IdSede, IdServicio, IdEstacion, FechaTrabajo)
);
GO

CREATE TABLE tur.Turnos (
    IdTurno BIGINT IDENTITY(1,1) PRIMARY KEY,
    NumeroTurno NVARCHAR(30) NOT NULL UNIQUE,
    IdCita BIGINT NULL,
    IdPaciente BIGINT NOT NULL,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    IdEstacion INT NULL,
    IdPrioridad INT NOT NULL,
    Estado NVARCHAR(30) NOT NULL CHECK (Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION','FINALIZADO','NO_SHOW','CANCELADO')),
    EmitidoEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    LlamadoEn DATETIME2 NULL,
    EnAtencionEn DATETIME2 NULL,
    FinalizadoEn DATETIME2 NULL,
    NoShowEn DATETIME2 NULL,
    LlamadoPor BIGINT NULL,
    AutorizadoEspecialPor BIGINT NULL,
    MotivoEspecial NVARCHAR(250) NULL,
    IdempotencyKey UNIQUEIDENTIFIER NULL,
    CONSTRAINT FK_Turnos_Citas FOREIGN KEY (IdCita) REFERENCES age.Citas(IdCita),
    CONSTRAINT FK_Turnos_Pacientes FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente),
    CONSTRAINT FK_Turnos_Sedes FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_Turnos_Servicios FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio),
    CONSTRAINT FK_Turnos_Estaciones FOREIGN KEY (IdEstacion) REFERENCES cat.Estaciones(IdEstacion),
    CONSTRAINT FK_Turnos_Prioridades FOREIGN KEY (IdPrioridad) REFERENCES cat.PrioridadesTurno(IdPrioridad),
    CONSTRAINT FK_Turnos_LlamadoPor FOREIGN KEY (LlamadoPor) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT FK_Turnos_AutorizadoEspecialPor FOREIGN KEY (AutorizadoEspecialPor) REFERENCES seg.Usuarios(IdUsuario)
);
GO

CREATE UNIQUE INDEX UX_Turnos_IdempotencyKey
ON tur.Turnos (IdempotencyKey)
WHERE IdempotencyKey IS NOT NULL;
GO

CREATE UNIQUE INDEX UX_TurnoActivoPorCita
ON tur.Turnos (IdCita)
WHERE IdCita IS NOT NULL AND Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION');
GO

CREATE INDEX IX_Turnos_Cola
ON tur.Turnos (IdSede, IdServicio, IdEstacion, Estado, IdPrioridad, EmitidoEn);
GO

CREATE TABLE tur.HistorialEstadoTurno (
    IdHistorial BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdTurno BIGINT NOT NULL,
    EstadoAnterior NVARCHAR(30) NULL,
    EstadoNuevo NVARCHAR(30) NOT NULL,
    CambiadoPor BIGINT NULL,
    FechaCambio DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Notas NVARCHAR(250) NULL,
    CONSTRAINT FK_HistorialEstadoTurno_Turnos FOREIGN KEY (IdTurno) REFERENCES tur.Turnos(IdTurno),
    CONSTRAINT FK_HistorialEstadoTurno_Usuarios FOREIGN KEY (CambiadoPor) REFERENCES seg.Usuarios(IdUsuario)
);
GO

CREATE TABLE tur.SnapshotsPantallaCola (
    IdSnapshot BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdSede INT NOT NULL,
    IdServicio INT NOT NULL,
    IdEstacion INT NULL,
    IdTurnoActual BIGINT NULL,
    GeneradoEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_SnapshotsPantallaCola_Sede FOREIGN KEY (IdSede) REFERENCES cat.Sedes(IdSede),
    CONSTRAINT FK_SnapshotsPantallaCola_Servicio FOREIGN KEY (IdServicio) REFERENCES cat.Servicios(IdServicio),
    CONSTRAINT FK_SnapshotsPantallaCola_Estacion FOREIGN KEY (IdEstacion) REFERENCES cat.Estaciones(IdEstacion),
    CONSTRAINT FK_SnapshotsPantallaCola_TurnoActual FOREIGN KEY (IdTurnoActual) REFERENCES tur.Turnos(IdTurno)
);
GO

/* =========================
   CONSULTA CLINICA
   ========================= */
CREATE TABLE cli.ConsultasClinicas (
    IdConsulta BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdTurno BIGINT NOT NULL,
    IdCita BIGINT NULL,
    IdPaciente BIGINT NOT NULL,
    IdMedico BIGINT NOT NULL,
    AbiertaEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CerradaEn DATETIME2 NULL,
    Estado NVARCHAR(30) NOT NULL CHECK (Estado IN ('ABIERTA','CERRADA')),
    MotivoConsulta NVARCHAR(500) NULL,
    HallazgosClinicos NVARCHAR(MAX) NULL,
    Evaluacion NVARCHAR(MAX) NULL,
    PlanTratamiento NVARCHAR(MAX) NULL,
    FirmaUsuarioId BIGINT NULL,
    FirmaRolId INT NULL,
    EstaBloqueada BIT NOT NULL DEFAULT 0,
    CONSTRAINT FK_ConsultasClinicas_Turnos FOREIGN KEY (IdTurno) REFERENCES tur.Turnos(IdTurno),
    CONSTRAINT FK_ConsultasClinicas_Citas FOREIGN KEY (IdCita) REFERENCES age.Citas(IdCita),
    CONSTRAINT FK_ConsultasClinicas_Pacientes FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente),
    CONSTRAINT FK_ConsultasClinicas_Medicos FOREIGN KEY (IdMedico) REFERENCES cat.Medicos(IdMedico),
    CONSTRAINT FK_ConsultasClinicas_FirmaUsuario FOREIGN KEY (FirmaUsuarioId) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT FK_ConsultasClinicas_FirmaRol FOREIGN KEY (FirmaRolId) REFERENCES seg.Roles(IdRol)
);
GO

CREATE TABLE cli.SignosVitales (
    IdSignoVital BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdConsulta BIGINT NOT NULL,
    Temperatura DECIMAL(4,1) NULL CHECK (Temperatura BETWEEN 30.0 AND 45.0),
    FrecuenciaCardiaca INT NULL CHECK (FrecuenciaCardiaca BETWEEN 20 AND 250),
    FrecuenciaRespiratoria INT NULL CHECK (FrecuenciaRespiratoria BETWEEN 5 AND 80),
    PresionSistolica INT NULL CHECK (PresionSistolica BETWEEN 50 AND 250),
    PresionDiastolica INT NULL CHECK (PresionDiastolica BETWEEN 30 AND 180),
    SaturacionOxigeno INT NULL CHECK (SaturacionOxigeno BETWEEN 50 AND 100),
    PesoKg DECIMAL(6,2) NULL CHECK (PesoKg BETWEEN 1 AND 500),
    TallaM DECIMAL(4,2) NULL CHECK (TallaM BETWEEN 0.30 AND 3.00),
    RegistradoEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_SignosVitales_Consultas FOREIGN KEY (IdConsulta) REFERENCES cli.ConsultasClinicas(IdConsulta)
);
GO

CREATE TABLE cli.DiagnosticosConsulta (
    IdDiagnosticoConsulta BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdConsulta BIGINT NOT NULL,
    IdDiagnostico INT NOT NULL,
    TipoDiagnostico NVARCHAR(30) NOT NULL DEFAULT 'PRINCIPAL',
    Notas NVARCHAR(250) NULL,
    CONSTRAINT FK_DiagnosticosConsulta_Consultas FOREIGN KEY (IdConsulta) REFERENCES cli.ConsultasClinicas(IdConsulta),
    CONSTRAINT FK_DiagnosticosConsulta_Diagnosticos FOREIGN KEY (IdDiagnostico) REFERENCES cat.Diagnosticos(IdDiagnostico)
);
GO

CREATE TABLE cli.CorreccionesConsulta (
    IdCorreccion BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdConsulta BIGINT NOT NULL,
    NotaCorreccion NVARCHAR(MAX) NOT NULL,
    Motivo NVARCHAR(250) NOT NULL,
    CreadoPor BIGINT NOT NULL,
    FechaCreacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_CorreccionesConsulta_Consultas FOREIGN KEY (IdConsulta) REFERENCES cli.ConsultasClinicas(IdConsulta),
    CONSTRAINT FK_CorreccionesConsulta_Usuarios FOREIGN KEY (CreadoPor) REFERENCES seg.Usuarios(IdUsuario)
);
GO

/* =========================
   RECETAS
   ========================= */
CREATE TABLE rec.Recetas (
    IdReceta BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdConsulta BIGINT NOT NULL,
    IdPaciente BIGINT NOT NULL,
    IdMedico BIGINT NOT NULL,
    EmitidaEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Estado NVARCHAR(30) NOT NULL DEFAULT 'EMITIDA',
    CONSTRAINT FK_Recetas_Consultas FOREIGN KEY (IdConsulta) REFERENCES cli.ConsultasClinicas(IdConsulta),
    CONSTRAINT FK_Recetas_Pacientes FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente),
    CONSTRAINT FK_Recetas_Medicos FOREIGN KEY (IdMedico) REFERENCES cat.Medicos(IdMedico)
);
GO

CREATE TABLE rec.DetalleReceta (
    IdDetalleReceta BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdReceta BIGINT NOT NULL,
    IdMedicamento INT NOT NULL,
    IdPrincipioActivo INT NOT NULL,
    Dosis NVARCHAR(100) NOT NULL,
    Frecuencia NVARCHAR(100) NOT NULL,
    DuracionDias INT NOT NULL CHECK (DuracionDias >= 1),
    ViaAdministracion NVARCHAR(80) NULL,
    Notas NVARCHAR(250) NULL,
    JustificacionDuplicidad NVARCHAR(250) NULL,
    CONSTRAINT FK_DetalleReceta_Recetas FOREIGN KEY (IdReceta) REFERENCES rec.Recetas(IdReceta),
    CONSTRAINT FK_DetalleReceta_Medicamentos FOREIGN KEY (IdMedicamento) REFERENCES cat.Medicamentos(IdMedicamento),
    CONSTRAINT FK_DetalleReceta_Principios FOREIGN KEY (IdPrincipioActivo) REFERENCES cat.PrincipiosActivos(IdPrincipioActivo)
);
GO

/* =========================
   ORDENES
   ========================= */
CREATE TABLE ord.OrdenesMedicas (
    IdOrden BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdConsulta BIGINT NOT NULL,
    IdPaciente BIGINT NOT NULL,
    IdMedico BIGINT NOT NULL,
    IdTipoOrden INT NOT NULL,
    Estado NVARCHAR(30) NOT NULL CHECK (Estado IN ('SOLICITADA','EN_PROCESO','COMPLETADA','ENTREGADA')),
    SolicitadaEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    RolResponsableId INT NULL,
    Notas NVARCHAR(250) NULL,
    CONSTRAINT FK_OrdenesMedicas_Consultas FOREIGN KEY (IdConsulta) REFERENCES cli.ConsultasClinicas(IdConsulta),
    CONSTRAINT FK_OrdenesMedicas_Pacientes FOREIGN KEY (IdPaciente) REFERENCES pac.Pacientes(IdPaciente),
    CONSTRAINT FK_OrdenesMedicas_Medicos FOREIGN KEY (IdMedico) REFERENCES cat.Medicos(IdMedico),
    CONSTRAINT FK_OrdenesMedicas_TiposOrden FOREIGN KEY (IdTipoOrden) REFERENCES cat.TiposOrden(IdTipoOrden),
    CONSTRAINT FK_OrdenesMedicas_Roles FOREIGN KEY (RolResponsableId) REFERENCES seg.Roles(IdRol)
);
GO

CREATE TABLE ord.DetalleOrden (
    IdDetalleOrden BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdOrden BIGINT NOT NULL,
    NombreEstudio NVARCHAR(150) NOT NULL,
    Descripcion NVARCHAR(250) NULL,
    CONSTRAINT FK_DetalleOrden_Ordenes FOREIGN KEY (IdOrden) REFERENCES ord.OrdenesMedicas(IdOrden)
);
GO

CREATE TABLE ord.HistorialEstadoOrden (
    IdHistorial BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdOrden BIGINT NOT NULL,
    EstadoAnterior NVARCHAR(30) NULL,
    EstadoNuevo NVARCHAR(30) NOT NULL,
    CambiadoPor BIGINT NULL,
    RolCambiadoPor INT NULL,
    FechaCambio DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Notas NVARCHAR(250) NULL,
    CONSTRAINT FK_HistorialEstadoOrden_Ordenes FOREIGN KEY (IdOrden) REFERENCES ord.OrdenesMedicas(IdOrden),
    CONSTRAINT FK_HistorialEstadoOrden_Usuarios FOREIGN KEY (CambiadoPor) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT FK_HistorialEstadoOrden_Roles FOREIGN KEY (RolCambiadoPor) REFERENCES seg.Roles(IdRol)
);
GO

/* =========================
   AUDITORIA E IDEMPOTENCIA
   ========================= */
CREATE TABLE aud.Auditoria (
    IdAuditoria BIGINT IDENTITY(1,1) PRIMARY KEY,
    NombreEntidad NVARCHAR(100) NOT NULL,
    IdEntidad NVARCHAR(80) NOT NULL,
    Accion NVARCHAR(50) NOT NULL,
    IdUsuario BIGINT NULL,
    IdRol INT NULL,
    FechaAccion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    AntesJson NVARCHAR(MAX) NULL,
    DespuesJson NVARCHAR(MAX) NULL,
    Motivo NVARCHAR(250) NULL,
    IpAddress NVARCHAR(50) NULL,
    CorrelationId UNIQUEIDENTIFIER NULL,
    CONSTRAINT FK_Auditoria_Usuarios FOREIGN KEY (IdUsuario) REFERENCES seg.Usuarios(IdUsuario),
    CONSTRAINT FK_Auditoria_Roles FOREIGN KEY (IdRol) REFERENCES seg.Roles(IdRol)
);
GO

CREATE INDEX IX_Auditoria_EntidadFecha
ON aud.Auditoria (NombreEntidad, IdEntidad, FechaAccion);
GO

CREATE TABLE tec.SolicitudesIdempotentes (
    IdSolicitud BIGINT IDENTITY(1,1) PRIMARY KEY,
    NombreOperacion NVARCHAR(80) NOT NULL,
    IdempotencyKey UNIQUEIDENTIFIER NOT NULL,
    HashRequest NVARCHAR(128) NULL,
    CodigoRespuesta INT NULL,
    CuerpoRespuesta NVARCHAR(MAX) NULL,
    CreadoEn DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    ExpiraEn DATETIME2 NULL,
    CONSTRAINT UQ_SolicitudesIdempotentes UNIQUE (NombreOperacion, IdempotencyKey)
);
GO

/* =========================
   DATOS INICIALES
   ========================= */
INSERT INTO seg.Roles (Codigo, Nombre, Descripcion) VALUES
('ADMIN','Administrador','Acceso total'),
('SUPERVISOR','Supervisor','Autoriza turnos especiales'),
('RECEPCION','Recepción','Gestiona citas y turnos'),
('MEDICO','Médico','Atiende consultas'),
('TECNICO','Técnico','Gestiona órdenes'),
('AUDITOR','Auditor','Consulta registros');
GO

INSERT INTO seg.Usuarios (IdRol, Usuario, HashPassword, NombreCompleto, Correo, Telefono)
SELECT
    r.IdRol,
    'admin',
    '$pbkdf2-sha256$29000$shZCiBECgPDe.39PqbUWgg$GZIh4pEPGt8ijRb7RnxKFmtKKk49xwZaPOercgfOUq8',
    'Administrador del Sistema',
    'admin@clinica.local',
    NULL
FROM seg.Roles r
WHERE r.Codigo = 'ADMIN'
  AND NOT EXISTS (SELECT 1 FROM seg.Usuarios u WHERE u.Usuario = 'admin');
GO

INSERT INTO cat.PrioridadesTurno (Codigo, Nombre, OrdenPrioridad, EsEspecial) VALUES
('ESPECIAL','Especial',1,1),
('EMBARAZO','Embarazo',2,0),
('DISCAPACIDAD','Discapacidad',2,0),
('ADULTO_MAYOR','Adulto mayor',2,0),
('NORMAL','Normal',3,0);
GO

INSERT INTO cat.TiposOrden (Codigo, Nombre) VALUES
('LAB','Laboratorio'),
('IMG','Imagen');
GO

INSERT INTO cfg.ParametrosSistema (Codigo, Valor, TipoDato, Descripcion) VALUES
('HORAS_MIN_REPROGRAMAR','4','INT','Horas mínimas antes del inicio para reprogramar'),
('MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD','3','INT','Máximo de citas activas confirmadas por paciente y especialidad'),
('MINUTOS_EXPIRACION_CITA_PENDIENTE','15','INT','Minutos para expirar cita pendiente'),
('MINUTOS_NO_SHOW','10','INT','Minutos para marcar no-show'),
('FAIRNESS_K','3','INT','Cantidad de prioritarios atendidos antes de un normal');
GO

/* =========================
   STORED PROCEDURES BASE
   ========================= */
CREATE OR ALTER PROCEDURE seg.sp_LoginUsuario
    @Usuario NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Usuario,
        u.HashPassword,
        u.NombreCompleto,
        u.Correo,
        u.IdRol,
        r.Codigo AS RolCodigo,
        r.Nombre AS RolNombre
    FROM seg.Usuarios u
    INNER JOIN seg.Roles r ON r.IdRol = u.IdRol
    WHERE u.Usuario = @Usuario
      AND u.Activo = 1
      AND r.Activo = 1;
END;
GO

CREATE OR ALTER PROCEDURE seg.sp_RegistrarSesionUsuario
    @IdUsuario BIGINT,
    @JtiToken NVARCHAR(120),
    @IpAddress NVARCHAR(50) = NULL,
    @UserAgent NVARCHAR(300) = NULL,
    @ExpiraEn DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM seg.Usuarios
        WHERE IdUsuario = @IdUsuario
          AND Activo = 1
    )
    BEGIN
        RAISERROR('USUARIO_NO_VALIDO', 16, 1);
        RETURN;
    END

    INSERT INTO seg.SesionesUsuario (IdUsuario, JtiToken, IpAddress, UserAgent, ExpiraEn)
    VALUES (@IdUsuario, @JtiToken, @IpAddress, @UserAgent, @ExpiraEn);

    SELECT CAST(SCOPE_IDENTITY() AS BIGINT) AS IdSesion;
END;
GO

CREATE OR ALTER PROCEDURE seg.sp_ObtenerUsuarioActual
    @IdUsuario BIGINT,
    @JtiToken NVARCHAR(120)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Usuario,
        u.NombreCompleto,
        u.Correo,
        u.IdRol,
        r.Codigo AS RolCodigo,
        r.Nombre AS RolNombre
    FROM seg.SesionesUsuario s
    INNER JOIN seg.Usuarios u ON u.IdUsuario = s.IdUsuario
    INNER JOIN seg.Roles r ON r.IdRol = u.IdRol
    WHERE s.IdUsuario = @IdUsuario
      AND s.JtiToken = @JtiToken
      AND s.RevocadoEn IS NULL
      AND s.ExpiraEn > SYSDATETIME()
      AND u.Activo = 1
      AND r.Activo = 1;
END;
GO

CREATE OR ALTER PROCEDURE age.sp_ReservarCita
    @CodigoCita NVARCHAR(40),
    @IdPaciente BIGINT,
    @IdSede INT,
    @IdServicio INT,
    @IdEspecialidad INT,
    @IdMedico BIGINT = NULL,
    @IdSlot BIGINT,
    @Canal NVARCHAR(30) = 'WEB',
    @CreadaPor BIGINT = NULL,
    @IdempotencyKey UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Capacidad INT, @Confirmadas INT, @ExpiraMinutos INT;

    BEGIN TRAN;

    IF @IdempotencyKey IS NOT NULL AND EXISTS (
        SELECT 1 FROM age.Citas WHERE IdempotencyKey = @IdempotencyKey
    )
    BEGIN
        RAISERROR('IDEMPOTENCY_KEY_DUPLICADA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @Capacidad = Capacidad, @Confirmadas = ConteoConfirmado
    FROM age.SlotsCita WITH (UPDLOCK, HOLDLOCK)
    WHERE IdSlot = @IdSlot;

    IF @Capacidad IS NULL
    BEGIN
        RAISERROR('SLOT_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @Confirmadas >= @Capacidad
    BEGIN
        RAISERROR('SIN_CUPO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @ExpiraMinutos = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'MINUTOS_EXPIRACION_CITA_PENDIENTE';

    INSERT INTO age.Citas
    (
        CodigoCita, IdPaciente, IdSede, IdServicio, IdEspecialidad,
        IdMedico, IdSlot, Estado, ExpiraEn, Canal, CreadaPor, IdempotencyKey
    )
    VALUES
    (
        @CodigoCita, @IdPaciente, @IdSede, @IdServicio, @IdEspecialidad,
        @IdMedico, @IdSlot, 'PENDIENTE', DATEADD(MINUTE, ISNULL(@ExpiraMinutos,15), SYSDATETIME()),
        @Canal, @CreadaPor, @IdempotencyKey
    );

    UPDATE age.SlotsCita
    SET ConteoReservado = ConteoReservado + 1
    WHERE IdSlot = @IdSlot;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (SCOPE_IDENTITY(), NULL, 'PENDIENTE', @CreadaPor, 'Reserva inicial');

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE age.sp_ConfirmarCita
    @IdCita BIGINT,
    @Usuario BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Estado NVARCHAR(30), @IdSlot BIGINT, @Capacidad INT, @Confirmadas INT;

    BEGIN TRAN;

    SELECT @Estado = Estado, @IdSlot = IdSlot
    FROM age.Citas WITH (UPDLOCK, HOLDLOCK)
    WHERE IdCita = @IdCita;

    IF @Estado IS NULL
    BEGIN
        RAISERROR('CITA_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @Estado <> 'PENDIENTE'
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_CONFIRMAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @Capacidad = Capacidad, @Confirmadas = ConteoConfirmado
    FROM age.SlotsCita WITH (UPDLOCK, HOLDLOCK)
    WHERE IdSlot = @IdSlot;

    IF @Confirmadas >= @Capacidad
    BEGIN
        RAISERROR('SIN_CUPO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE age.Citas
    SET Estado = 'CONFIRMADA',
        ConfirmadaEn = SYSDATETIME()
    WHERE IdCita = @IdCita;

    UPDATE age.SlotsCita
    SET ConteoConfirmado = ConteoConfirmado + 1
    WHERE IdSlot = @IdSlot;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdCita, 'PENDIENTE', 'CONFIRMADA', @Usuario, 'Confirmación de cita');

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE tur.sp_GenerarTurno
    @NumeroTurno NVARCHAR(30),
    @IdCita BIGINT = NULL,
    @IdPaciente BIGINT,
    @IdSede INT,
    @IdServicio INT,
    @IdEstacion INT = NULL,
    @IdPrioridad INT,
    @Usuario BIGINT = NULL,
    @AutorizadoEspecialPor BIGINT = NULL,
    @MotivoEspecial NVARCHAR(250) = NULL,
    @IdempotencyKey UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRAN;

    IF @IdCita IS NOT NULL AND EXISTS (
        SELECT 1 FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
        WHERE IdCita = @IdCita AND Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
    )
    BEGIN
        RAISERROR('TURNO_DUPLICADO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @IdempotencyKey IS NOT NULL AND EXISTS (
        SELECT 1 FROM tur.Turnos WHERE IdempotencyKey = @IdempotencyKey
    )
    BEGIN
        RAISERROR('IDEMPOTENCY_KEY_DUPLICADA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    INSERT INTO tur.Turnos
    (
        NumeroTurno, IdCita, IdPaciente, IdSede, IdServicio, IdEstacion,
        IdPrioridad, Estado, LlamadoPor, AutorizadoEspecialPor, MotivoEspecial, IdempotencyKey
    )
    VALUES
    (
        @NumeroTurno, @IdCita, @IdPaciente, @IdSede, @IdServicio, @IdEstacion,
        @IdPrioridad, 'EN_COLA', @Usuario, @AutorizadoEspecialPor, @MotivoEspecial, @IdempotencyKey
    );

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (SCOPE_IDENTITY(), NULL, 'EN_COLA', @Usuario, 'Turno generado');

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE tur.sp_LlamarSiguienteTurno
    @IdSede INT,
    @IdServicio INT,
    @IdEstacion INT = NULL,
    @Usuario BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IdTurno BIGINT;

    BEGIN TRAN;

    ;WITH Siguiente AS (
        SELECT TOP 1 T.IdTurno
        FROM tur.Turnos T WITH (UPDLOCK, READPAST, ROWLOCK)
        INNER JOIN cat.PrioridadesTurno P ON P.IdPrioridad = T.IdPrioridad
        WHERE T.IdSede = @IdSede
          AND T.IdServicio = @IdServicio
          AND ((@IdEstacion IS NULL AND T.IdEstacion IS NULL) OR T.IdEstacion = @IdEstacion)
          AND T.Estado = 'EN_COLA'
        ORDER BY P.OrdenPrioridad ASC, T.EmitidoEn ASC
    )
    SELECT @IdTurno = IdTurno FROM Siguiente;

    IF @IdTurno IS NULL
    BEGIN
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE tur.Turnos
    SET Estado = 'LLAMADO',
        LlamadoEn = SYSDATETIME(),
        LlamadoPor = @Usuario
    WHERE IdTurno = @IdTurno;

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdTurno, 'EN_COLA', 'LLAMADO', @Usuario, 'Llamado del siguiente turno');

    COMMIT TRAN;

    SELECT * FROM tur.Turnos WHERE IdTurno = @IdTurno;
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_AbrirConsulta
    @IdTurno BIGINT,
    @IdCita BIGINT = NULL,
    @IdPaciente BIGINT,
    @IdMedico BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EstadoTurno NVARCHAR(30);

    BEGIN TRAN;

    SELECT @EstadoTurno = Estado
    FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
    WHERE IdTurno = @IdTurno;

    IF @EstadoTurno NOT IN ('LLAMADO','EN_ATENCION')
    BEGIN
        RAISERROR('TURNO_NO_VALIDO_PARA_CONSULTA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    INSERT INTO cli.ConsultasClinicas
    (
        IdTurno, IdCita, IdPaciente, IdMedico, Estado
    )
    VALUES
    (
        @IdTurno, @IdCita, @IdPaciente, @IdMedico, 'ABIERTA'
    );

    UPDATE tur.Turnos
    SET Estado = 'EN_ATENCION',
        EnAtencionEn = SYSDATETIME()
    WHERE IdTurno = @IdTurno;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_CerrarConsulta
    @IdConsulta BIGINT,
    @FirmaUsuarioId BIGINT,
    @FirmaRolId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ExisteDiagnostico INT;

    BEGIN TRAN;

    SELECT @ExisteDiagnostico = COUNT(*)
    FROM cli.DiagnosticosConsulta
    WHERE IdConsulta = @IdConsulta;

    IF @ExisteDiagnostico < 1
    BEGIN
        RAISERROR('CONSULTA_SIN_DIAGNOSTICO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE cli.ConsultasClinicas
    SET Estado = 'CERRADA',
        CerradaEn = SYSDATETIME(),
        FirmaUsuarioId = @FirmaUsuarioId,
        FirmaRolId = @FirmaRolId,
        EstaBloqueada = 1
    WHERE IdConsulta = @IdConsulta
      AND Estado = 'ABIERTA';

    COMMIT TRAN;
END;
GO

CREATE OR ALTER TRIGGER cli.tr_BloquearEdicionConsultaCerrada
ON cli.ConsultasClinicas
INSTEAD OF UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN deleted d ON i.IdConsulta = d.IdConsulta
        WHERE d.EstaBloqueada = 1
    )
    BEGIN
        RAISERROR('CONSULTA_CERRADA_INMUTABLE', 16, 1);
        RETURN;
    END

    UPDATE C
    SET
        C.IdTurno = I.IdTurno,
        C.IdCita = I.IdCita,
        C.IdPaciente = I.IdPaciente,
        C.IdMedico = I.IdMedico,
        C.AbiertaEn = I.AbiertaEn,
        C.CerradaEn = I.CerradaEn,
        C.Estado = I.Estado,
        C.MotivoConsulta = I.MotivoConsulta,
        C.HallazgosClinicos = I.HallazgosClinicos,
        C.Evaluacion = I.Evaluacion,
        C.PlanTratamiento = I.PlanTratamiento,
        C.FirmaUsuarioId = I.FirmaUsuarioId,
        C.FirmaRolId = I.FirmaRolId,
        C.EstaBloqueada = I.EstaBloqueada
    FROM cli.ConsultasClinicas C
    INNER JOIN inserted I ON C.IdConsulta = I.IdConsulta;
END;
GO

CREATE OR ALTER PROCEDURE rec.sp_CrearReceta
    @IdConsulta BIGINT,
    @IdPaciente BIGINT,
    @IdMedico BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EstadoConsulta NVARCHAR(30);

    SELECT @EstadoConsulta = Estado
    FROM cli.ConsultasClinicas
    WHERE IdConsulta = @IdConsulta;

    IF @EstadoConsulta <> 'CERRADA'
    BEGIN
        RAISERROR('CONSULTA_NO_CERRADA', 16, 1);
        RETURN;
    END

    INSERT INTO rec.Recetas (IdConsulta, IdPaciente, IdMedico)
    VALUES (@IdConsulta, @IdPaciente, @IdMedico);
END;
GO

CREATE OR ALTER PROCEDURE rec.sp_AgregarDetalleReceta
    @IdReceta BIGINT,
    @IdPaciente BIGINT,
    @IdMedicamento INT,
    @IdPrincipioActivo INT,
    @Dosis NVARCHAR(100),
    @Frecuencia NVARCHAR(100),
    @DuracionDias INT,
    @ViaAdministracion NVARCHAR(80) = NULL,
    @Notas NVARCHAR(250) = NULL,
    @JustificacionDuplicidad NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (
        SELECT 1
        FROM pac.AlergiasPaciente
        WHERE IdPaciente = @IdPaciente
          AND (IdMedicamento = @IdMedicamento OR IdPrincipioActivo = @IdPrincipioActivo)
    )
    BEGIN
        RAISERROR('ALERGIA_MEDICAMENTO', 16, 1);
        RETURN;
    END

    IF EXISTS (
        SELECT 1
        FROM rec.DetalleReceta
        WHERE IdReceta = @IdReceta
          AND IdPrincipioActivo = @IdPrincipioActivo
    ) AND (@JustificacionDuplicidad IS NULL OR LTRIM(RTRIM(@JustificacionDuplicidad)) = '')
    BEGIN
        RAISERROR('PRINCIPIO_ACTIVO_DUPLICADO', 16, 1);
        RETURN;
    END

    INSERT INTO rec.DetalleReceta
    (
        IdReceta, IdMedicamento, IdPrincipioActivo,
        Dosis, Frecuencia, DuracionDias, ViaAdministracion, Notas, JustificacionDuplicidad
    )
    VALUES
    (
        @IdReceta, @IdMedicamento, @IdPrincipioActivo,
        @Dosis, @Frecuencia, @DuracionDias, @ViaAdministracion, @Notas, @JustificacionDuplicidad
    );
END;
GO

CREATE OR ALTER PROCEDURE ord.sp_CrearOrdenMedica
    @IdConsulta BIGINT,
    @IdPaciente BIGINT,
    @IdMedico BIGINT,
    @IdTipoOrden INT,
    @RolResponsableId INT = NULL,
    @Notas NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    INSERT INTO ord.OrdenesMedicas
    (
        IdConsulta, IdPaciente, IdMedico, IdTipoOrden, Estado, RolResponsableId, Notas
    )
    VALUES
    (
        @IdConsulta, @IdPaciente, @IdMedico, @IdTipoOrden, 'SOLICITADA', @RolResponsableId, @Notas
    );
END;
GO

CREATE OR ALTER PROCEDURE ord.sp_CambiarEstadoOrden
    @IdOrden BIGINT,
    @NuevoEstado NVARCHAR(30),
    @CambiadoPor BIGINT = NULL,
    @RolCambiadoPor INT = NULL,
    @Notas NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EstadoAnterior NVARCHAR(30);

    SELECT @EstadoAnterior = Estado
    FROM ord.OrdenesMedicas
    WHERE IdOrden = @IdOrden;

    IF @EstadoAnterior IS NULL
    BEGIN
        RAISERROR('ORDEN_NO_EXISTE', 16, 1);
        RETURN;
    END

    UPDATE ord.OrdenesMedicas
    SET Estado = @NuevoEstado
    WHERE IdOrden = @IdOrden;

    INSERT INTO ord.HistorialEstadoOrden
    (
        IdOrden, EstadoAnterior, EstadoNuevo, CambiadoPor, RolCambiadoPor, Notas
    )
    VALUES
    (
        @IdOrden, @EstadoAnterior, @NuevoEstado, @CambiadoPor, @RolCambiadoPor, @Notas
    );
END;
GO

/* =========================
   DW
   ========================= */
USE ClinicaIntegralDW;
GO

CREATE TABLE dbo.DimFecha (
    IdFecha INT PRIMARY KEY,
    Fecha DATE NOT NULL UNIQUE,
    Anio INT NOT NULL,
    Mes INT NOT NULL,
    Dia INT NOT NULL,
    Semana INT NOT NULL,
    Hora INT NULL
);
GO

CREATE TABLE dbo.DimSede (
    IdSedeDW INT IDENTITY(1,1) PRIMARY KEY,
    IdSedeOLTP INT NOT NULL UNIQUE,
    Codigo NVARCHAR(30) NOT NULL,
    Nombre NVARCHAR(120) NOT NULL
);
GO

CREATE TABLE dbo.DimServicio (
    IdServicioDW INT IDENTITY(1,1) PRIMARY KEY,
    IdServicioOLTP INT NOT NULL UNIQUE,
    Codigo NVARCHAR(30) NOT NULL,
    Nombre NVARCHAR(120) NOT NULL
);
GO

CREATE TABLE dbo.DimMedico (
    IdMedicoDW INT IDENTITY(1,1) PRIMARY KEY,
    IdMedicoOLTP BIGINT NOT NULL UNIQUE,
    NombreMedico NVARCHAR(150) NOT NULL
);
GO

CREATE TABLE dbo.DimPrioridadTurno (
    IdPrioridadDW INT IDENTITY(1,1) PRIMARY KEY,
    IdPrioridadOLTP INT NOT NULL UNIQUE,
    Codigo NVARCHAR(30) NOT NULL,
    Nombre NVARCHAR(80) NOT NULL
);
GO

CREATE TABLE dbo.DimPaciente (
    IdPacienteDW BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdPacienteOLTP BIGINT NOT NULL UNIQUE,
    Sexo CHAR(1) NULL,
    EsAdultoMayor BIT NULL,
    TieneDiscapacidad BIT NULL,
    EsEmbarazada BIT NULL
);
GO

CREATE TABLE dbo.FactCitas (
    IdFactCita BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdFecha INT NOT NULL,
    IdSedeDW INT NOT NULL,
    IdServicioDW INT NOT NULL,
    IdMedicoDW INT NULL,
    IdPacienteDW BIGINT NULL,
    CantidadCitas INT NOT NULL DEFAULT 1,
    Estado NVARCHAR(30) NOT NULL
);
GO

CREATE TABLE dbo.FactAtenciones (
    IdFactAtencion BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdFecha INT NOT NULL,
    IdSedeDW INT NOT NULL,
    IdServicioDW INT NOT NULL,
    IdMedicoDW INT NULL,
    IdPrioridadDW INT NULL,
    TiempoEsperaMin INT NULL,
    TiempoAtencionMin INT NULL,
    CantidadAtenciones INT NOT NULL DEFAULT 1
);
GO

CREATE TABLE dbo.FactRecetas (
    IdFactReceta BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdFecha INT NOT NULL,
    IdServicioDW INT NOT NULL,
    IdMedicoDW INT NULL,
    CantidadRecetas INT NOT NULL DEFAULT 1
);
GO

CREATE TABLE dbo.FactOrdenes (
    IdFactOrden BIGINT IDENTITY(1,1) PRIMARY KEY,
    IdFecha INT NOT NULL,
    IdServicioDW INT NOT NULL,
    IdMedicoDW INT NULL,
    CantidadOrdenes INT NOT NULL DEFAULT 1,
    Estado NVARCHAR(30) NOT NULL
);
GO

CREATE TABLE dbo.CuboAtencionesDiaSedeEspecialidad (
    IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
    Fecha DATE NOT NULL,
    Sede NVARCHAR(120) NOT NULL,
    Servicio NVARCHAR(120) NOT NULL,
    Atenciones INT NOT NULL,
    EsperaPromedioMin DECIMAL(10,2) NULL,
    SlaPorcentaje DECIMAL(10,2) NULL
);
GO

CREATE TABLE dbo.CuboEsperaHoraSede (
    IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
    Fecha DATE NOT NULL,
    Hora INT NOT NULL,
    Sede NVARCHAR(120) NOT NULL,
    EsperaPromedioMin DECIMAL(10,2) NULL
);
GO

CREATE TABLE dbo.CuboPrioridadesSemanaSede (
    IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
    Anio INT NOT NULL,
    Semana INT NOT NULL,
    Sede NVARCHAR(120) NOT NULL,
    Prioridad NVARCHAR(80) NOT NULL,
    Cantidad INT NOT NULL
);
GO

CREATE TABLE dbo.CuboRecetasMesEspecialidad (
    IdRegistro BIGINT IDENTITY(1,1) PRIMARY KEY,
    Anio INT NOT NULL,
    Mes INT NOT NULL,
    Servicio NVARCHAR(120) NOT NULL,
    CantidadRecetas INT NOT NULL
);
GO
