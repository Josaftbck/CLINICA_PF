USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER TRIGGER cli.tr_BloquearEdicionConsultaCerrada
ON cli.ConsultasClinicas
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN deleted d ON d.IdConsulta = i.IdConsulta
        WHERE d.EstaBloqueada = 1
          AND (
              ISNULL(i.IdTurno, -1) <> ISNULL(d.IdTurno, -1)
              OR ISNULL(i.IdCita, -1) <> ISNULL(d.IdCita, -1)
              OR ISNULL(i.IdPaciente, -1) <> ISNULL(d.IdPaciente, -1)
              OR ISNULL(i.IdMedico, -1) <> ISNULL(d.IdMedico, -1)
              OR ISNULL(i.Estado, '') <> ISNULL(d.Estado, '')
              OR ISNULL(i.MotivoConsulta, '') <> ISNULL(d.MotivoConsulta, '')
              OR ISNULL(i.HallazgosClinicos, '') <> ISNULL(d.HallazgosClinicos, '')
              OR ISNULL(i.Evaluacion, '') <> ISNULL(d.Evaluacion, '')
              OR ISNULL(i.PlanTratamiento, '') <> ISNULL(d.PlanTratamiento, '')
          )
    )
    BEGIN
        RAISERROR('CONSULTA_CERRADA_INMUTABLE', 16, 1);
        RETURN;
    END

    UPDATE c
    SET
        IdTurno = i.IdTurno,
        IdCita = i.IdCita,
        IdPaciente = i.IdPaciente,
        IdMedico = i.IdMedico,
        AbiertaEn = i.AbiertaEn,
        CerradaEn = i.CerradaEn,
        Estado = i.Estado,
        MotivoConsulta = i.MotivoConsulta,
        HallazgosClinicos = i.HallazgosClinicos,
        Evaluacion = i.Evaluacion,
        PlanTratamiento = i.PlanTratamiento,
        FirmaUsuarioId = i.FirmaUsuarioId,
        FirmaRolId = i.FirmaRolId,
        EstaBloqueada = i.EstaBloqueada
    FROM cli.ConsultasClinicas c
    INNER JOIN inserted i ON i.IdConsulta = c.IdConsulta;
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_AbrirConsulta
    @IdTurno BIGINT,
    @IdMedico BIGINT,
    @MotivoConsulta NVARCHAR(500) = NULL,
    @HallazgosClinicos NVARCHAR(MAX) = NULL,
    @Evaluacion NVARCHAR(MAX) = NULL,
    @PlanTratamiento NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @EstadoTurno NVARCHAR(30),
        @IdCita BIGINT,
        @IdPaciente BIGINT,
        @IdConsulta BIGINT;

    BEGIN TRAN;

    SELECT
        @EstadoTurno = Estado,
        @IdCita = IdCita,
        @IdPaciente = IdPaciente
    FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
    WHERE IdTurno = @IdTurno;

    IF @EstadoTurno IS NULL
    BEGIN
        RAISERROR('TURNO_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EstadoTurno NOT IN ('LLAMADO','EN_ATENCION')
    BEGIN
        RAISERROR('TURNO_NO_VALIDO_PARA_CONSULTA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF EXISTS (
        SELECT 1
        FROM cli.ConsultasClinicas WITH (UPDLOCK, HOLDLOCK)
        WHERE IdTurno = @IdTurno
          AND Estado = 'ABIERTA'
    )
    BEGIN
        RAISERROR('CONSULTA_ABIERTA_EXISTENTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    INSERT INTO cli.ConsultasClinicas
    (
        IdTurno, IdCita, IdPaciente, IdMedico, Estado,
        MotivoConsulta, HallazgosClinicos, Evaluacion, PlanTratamiento
    )
    VALUES
    (
        @IdTurno, @IdCita, @IdPaciente, @IdMedico, 'ABIERTA',
        @MotivoConsulta, @HallazgosClinicos, @Evaluacion, @PlanTratamiento
    );

    SET @IdConsulta = SCOPE_IDENTITY();

    UPDATE tur.Turnos
    SET Estado = 'EN_ATENCION',
        EnAtencionEn = ISNULL(EnAtencionEn, SYSDATETIME())
    WHERE IdTurno = @IdTurno;

    INSERT INTO aud.Auditoria (NombreEntidad, IdEntidad, Accion, IdUsuario, Motivo)
    VALUES ('cli.ConsultasClinicas', CONVERT(NVARCHAR(80), @IdConsulta), 'ABRIR', NULL, 'Apertura de consulta Semana 6');

    SELECT
        c.IdConsulta, c.IdTurno, c.IdCita, c.IdPaciente,
        CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
        c.IdMedico, c.AbiertaEn, c.CerradaEn, c.Estado,
        c.MotivoConsulta, c.HallazgosClinicos, c.Evaluacion, c.PlanTratamiento, c.EstaBloqueada
    FROM cli.ConsultasClinicas c
    INNER JOIN pac.Pacientes p ON p.IdPaciente = c.IdPaciente
    WHERE c.IdConsulta = @IdConsulta;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_AgregarSignosVitales
    @IdConsulta BIGINT,
    @Temperatura DECIMAL(4,1) = NULL,
    @FrecuenciaCardiaca INT = NULL,
    @FrecuenciaRespiratoria INT = NULL,
    @PresionSistolica INT = NULL,
    @PresionDiastolica INT = NULL,
    @SaturacionOxigeno INT = NULL,
    @PesoKg DECIMAL(6,2) = NULL,
    @TallaM DECIMAL(4,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM cli.ConsultasClinicas WHERE IdConsulta = @IdConsulta)
    BEGIN
        RAISERROR('CONSULTA_NO_EXISTE', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM cli.ConsultasClinicas WHERE IdConsulta = @IdConsulta AND Estado = 'CERRADA')
    BEGIN
        RAISERROR('CONSULTA_CERRADA_INMUTABLE', 16, 1);
        RETURN;
    END

    INSERT INTO cli.SignosVitales
    (
        IdConsulta, Temperatura, FrecuenciaCardiaca, FrecuenciaRespiratoria,
        PresionSistolica, PresionDiastolica, SaturacionOxigeno, PesoKg, TallaM
    )
    VALUES
    (
        @IdConsulta, @Temperatura, @FrecuenciaCardiaca, @FrecuenciaRespiratoria,
        @PresionSistolica, @PresionDiastolica, @SaturacionOxigeno, @PesoKg, @TallaM
    );

    SELECT
        IdSignoVital, IdConsulta, Temperatura, FrecuenciaCardiaca, FrecuenciaRespiratoria,
        PresionSistolica, PresionDiastolica, SaturacionOxigeno, PesoKg, TallaM, RegistradoEn
    FROM cli.SignosVitales
    WHERE IdSignoVital = SCOPE_IDENTITY();
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_AgregarDiagnosticoConsulta
    @IdConsulta BIGINT,
    @IdDiagnostico INT,
    @TipoDiagnostico NVARCHAR(30) = 'PRINCIPAL',
    @Notas NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM cli.ConsultasClinicas WHERE IdConsulta = @IdConsulta)
    BEGIN
        RAISERROR('CONSULTA_NO_EXISTE', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM cli.ConsultasClinicas WHERE IdConsulta = @IdConsulta AND Estado = 'CERRADA')
    BEGIN
        RAISERROR('CONSULTA_CERRADA_INMUTABLE', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM cat.Diagnosticos WHERE IdDiagnostico = @IdDiagnostico AND Activo = 1)
    BEGIN
        RAISERROR('DIAGNOSTICO_NO_VALIDO', 16, 1);
        RETURN;
    END

    INSERT INTO cli.DiagnosticosConsulta (IdConsulta, IdDiagnostico, TipoDiagnostico, Notas)
    VALUES (@IdConsulta, @IdDiagnostico, @TipoDiagnostico, @Notas);

    SELECT
        dc.IdDiagnosticoConsulta, dc.IdConsulta, dc.IdDiagnostico,
        d.Codigo AS CodigoDiagnostico, d.Nombre AS Diagnostico,
        dc.TipoDiagnostico, dc.Notas
    FROM cli.DiagnosticosConsulta dc
    INNER JOIN cat.Diagnosticos d ON d.IdDiagnostico = dc.IdDiagnostico
    WHERE dc.IdDiagnosticoConsulta = SCOPE_IDENTITY();
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_AgregarCorreccionConsulta
    @IdConsulta BIGINT,
    @NotaCorreccion NVARCHAR(MAX),
    @Motivo NVARCHAR(250),
    @CreadoPor BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IdCorreccion BIGINT;

    IF NOT EXISTS (SELECT 1 FROM cli.ConsultasClinicas WHERE IdConsulta = @IdConsulta)
    BEGIN
        RAISERROR('CONSULTA_NO_EXISTE', 16, 1);
        RETURN;
    END

    IF NULLIF(LTRIM(RTRIM(@Motivo)), '') IS NULL
    BEGIN
        RAISERROR('MOTIVO_CORRECCION_REQUERIDO', 16, 1);
        RETURN;
    END

    BEGIN TRAN;

    INSERT INTO cli.CorreccionesConsulta (IdConsulta, NotaCorreccion, Motivo, CreadoPor)
    VALUES (@IdConsulta, @NotaCorreccion, @Motivo, @CreadoPor);

    SET @IdCorreccion = SCOPE_IDENTITY();

    INSERT INTO aud.Auditoria (NombreEntidad, IdEntidad, Accion, IdUsuario, Motivo, DespuesJson)
    VALUES (
        'cli.CorreccionesConsulta',
        CONVERT(NVARCHAR(80), @IdCorreccion),
        'CORREGIR',
        @CreadoPor,
        @Motivo,
        CONCAT('{"IdConsulta":', @IdConsulta, '}')
    );

    SELECT IdCorreccion, IdConsulta, NotaCorreccion, Motivo, CreadoPor, FechaCreacion
    FROM cli.CorreccionesConsulta
    WHERE IdCorreccion = @IdCorreccion;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE cli.sp_CerrarConsulta
    @IdConsulta BIGINT,
    @FirmaUsuarioId BIGINT,
    @FirmaRolId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @ExisteDiagnostico INT,
        @EstadoConsulta NVARCHAR(30),
        @RolFirma INT;

    BEGIN TRAN;

    SELECT @EstadoConsulta = Estado
    FROM cli.ConsultasClinicas WITH (UPDLOCK, HOLDLOCK)
    WHERE IdConsulta = @IdConsulta;

    IF @EstadoConsulta IS NULL
    BEGIN
        RAISERROR('CONSULTA_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EstadoConsulta <> 'ABIERTA'
    BEGIN
        RAISERROR('CONSULTA_CERRADA_INMUTABLE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @ExisteDiagnostico = COUNT(1)
    FROM cli.DiagnosticosConsulta
    WHERE IdConsulta = @IdConsulta;

    IF @ExisteDiagnostico < 1
    BEGIN
        RAISERROR('CONSULTA_SIN_DIAGNOSTICO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @RolFirma = ISNULL(@FirmaRolId, u.IdRol)
    FROM seg.Usuarios u
    WHERE u.IdUsuario = @FirmaUsuarioId
      AND u.Activo = 1;

    UPDATE cli.ConsultasClinicas
    SET Estado = 'CERRADA',
        CerradaEn = SYSDATETIME(),
        FirmaUsuarioId = @FirmaUsuarioId,
        FirmaRolId = @RolFirma,
        EstaBloqueada = 1
    WHERE IdConsulta = @IdConsulta
      AND Estado = 'ABIERTA';

    INSERT INTO aud.Auditoria (NombreEntidad, IdEntidad, Accion, IdUsuario, IdRol, Motivo)
    VALUES ('cli.ConsultasClinicas', CONVERT(NVARCHAR(80), @IdConsulta), 'CERRAR', @FirmaUsuarioId, @RolFirma, 'Cierre de consulta Semana 6');

    SELECT
        IdConsulta, IdTurno, IdCita, IdPaciente, IdMedico,
        AbiertaEn, CerradaEn, Estado, MotivoConsulta, HallazgosClinicos,
        Evaluacion, PlanTratamiento, EstaBloqueada
    FROM cli.ConsultasClinicas
    WHERE IdConsulta = @IdConsulta;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE rec.sp_CrearReceta
    @IdConsulta BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @EstadoConsulta NVARCHAR(30),
        @IdPaciente BIGINT,
        @IdMedico BIGINT,
        @IdReceta BIGINT;

    SELECT
        @EstadoConsulta = Estado,
        @IdPaciente = IdPaciente,
        @IdMedico = IdMedico
    FROM cli.ConsultasClinicas
    WHERE IdConsulta = @IdConsulta;

    IF @EstadoConsulta IS NULL
    BEGIN
        RAISERROR('CONSULTA_NO_EXISTE', 16, 1);
        RETURN;
    END

    IF @EstadoConsulta <> 'CERRADA'
    BEGIN
        RAISERROR('CONSULTA_NO_CERRADA', 16, 1);
        RETURN;
    END

    INSERT INTO rec.Recetas (IdConsulta, IdPaciente, IdMedico)
    VALUES (@IdConsulta, @IdPaciente, @IdMedico);

    SET @IdReceta = SCOPE_IDENTITY();

    SELECT IdReceta, IdConsulta, IdPaciente, IdMedico, EmitidaEn, Estado
    FROM rec.Recetas
    WHERE IdReceta = @IdReceta;
END;
GO

CREATE OR ALTER PROCEDURE rec.sp_AgregarDetalleReceta
    @IdReceta BIGINT,
    @IdMedicamento INT,
    @Dosis NVARCHAR(100),
    @Frecuencia NVARCHAR(100),
    @DuracionDias INT,
    @ViaAdministracion NVARCHAR(80) = NULL,
    @Notas NVARCHAR(250) = NULL,
    @JustificacionDuplicidad NVARCHAR(250) = NULL,
    @Usuario BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @IdPaciente BIGINT,
        @IdPrincipioActivo INT,
        @IdDetalle BIGINT;

    SELECT @IdPaciente = IdPaciente
    FROM rec.Recetas
    WHERE IdReceta = @IdReceta;

    IF @IdPaciente IS NULL
    BEGIN
        RAISERROR('RECETA_NO_EXISTE', 16, 1);
        RETURN;
    END

    SELECT @IdPrincipioActivo = IdPrincipioActivo
    FROM cat.Medicamentos
    WHERE IdMedicamento = @IdMedicamento
      AND Activo = 1;

    IF @IdPrincipioActivo IS NULL
    BEGIN
        RAISERROR('MEDICAMENTO_NO_VALIDO', 16, 1);
        RETURN;
    END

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
    ) AND NULLIF(LTRIM(RTRIM(ISNULL(@JustificacionDuplicidad, ''))), '') IS NULL
    BEGIN
        RAISERROR('PRINCIPIO_ACTIVO_DUPLICADO', 16, 1);
        RETURN;
    END

    BEGIN TRAN;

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

    SET @IdDetalle = SCOPE_IDENTITY();

    IF NULLIF(LTRIM(RTRIM(ISNULL(@JustificacionDuplicidad, ''))), '') IS NOT NULL
    BEGIN
        INSERT INTO aud.Auditoria (NombreEntidad, IdEntidad, Accion, IdUsuario, Motivo)
        VALUES ('rec.DetalleReceta', CONVERT(NVARCHAR(80), @IdDetalle), 'DUPLICIDAD_JUSTIFICADA', @Usuario, @JustificacionDuplicidad);
    END

    SELECT
        dr.IdDetalleReceta, dr.IdReceta, dr.IdMedicamento, m.Nombre AS Medicamento,
        dr.IdPrincipioActivo, pa.Nombre AS PrincipioActivo, dr.Dosis, dr.Frecuencia,
        dr.DuracionDias, dr.ViaAdministracion, dr.Notas, dr.JustificacionDuplicidad
    FROM rec.DetalleReceta dr
    INNER JOIN cat.Medicamentos m ON m.IdMedicamento = dr.IdMedicamento
    INNER JOIN cat.PrincipiosActivos pa ON pa.IdPrincipioActivo = dr.IdPrincipioActivo
    WHERE dr.IdDetalleReceta = @IdDetalle;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE ord.sp_CrearOrdenMedica
    @IdConsulta BIGINT,
    @IdTipoOrden INT,
    @RolResponsableId INT = NULL,
    @Notas NVARCHAR(250) = NULL,
    @Usuario BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @EstadoConsulta NVARCHAR(30),
        @IdPaciente BIGINT,
        @IdMedico BIGINT,
        @IdOrden BIGINT;

    SELECT
        @EstadoConsulta = Estado,
        @IdPaciente = IdPaciente,
        @IdMedico = IdMedico
    FROM cli.ConsultasClinicas
    WHERE IdConsulta = @IdConsulta;

    IF @EstadoConsulta IS NULL
    BEGIN
        RAISERROR('CONSULTA_NO_EXISTE', 16, 1);
        RETURN;
    END

    IF @EstadoConsulta <> 'CERRADA'
    BEGIN
        RAISERROR('CONSULTA_NO_CERRADA', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM cat.TiposOrden WHERE IdTipoOrden = @IdTipoOrden AND Activo = 1)
    BEGIN
        RAISERROR('TIPO_ORDEN_NO_VALIDO', 16, 1);
        RETURN;
    END

    BEGIN TRAN;

    INSERT INTO ord.OrdenesMedicas
    (
        IdConsulta, IdPaciente, IdMedico, IdTipoOrden, Estado, RolResponsableId, Notas
    )
    VALUES
    (
        @IdConsulta, @IdPaciente, @IdMedico, @IdTipoOrden, 'SOLICITADA', @RolResponsableId, @Notas
    );

    SET @IdOrden = SCOPE_IDENTITY();

    INSERT INTO ord.HistorialEstadoOrden (IdOrden, EstadoAnterior, EstadoNuevo, CambiadoPor, RolCambiadoPor, Notas)
    SELECT @IdOrden, NULL, 'SOLICITADA', @Usuario, u.IdRol, 'Orden creada'
    FROM seg.Usuarios u
    WHERE u.IdUsuario = @Usuario;

    INSERT INTO aud.Auditoria (NombreEntidad, IdEntidad, Accion, IdUsuario, Motivo)
    VALUES ('ord.OrdenesMedicas', CONVERT(NVARCHAR(80), @IdOrden), 'CREAR', @Usuario, @Notas);

    SELECT
        o.IdOrden, o.IdConsulta, o.IdPaciente, o.IdMedico, o.IdTipoOrden,
        t.Nombre AS TipoOrden, o.Estado, o.SolicitadaEn, o.RolResponsableId, o.Notas
    FROM ord.OrdenesMedicas o
    INNER JOIN cat.TiposOrden t ON t.IdTipoOrden = o.IdTipoOrden
    WHERE o.IdOrden = @IdOrden;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE ord.sp_AgregarDetalleOrden
    @IdOrden BIGINT,
    @NombreEstudio NVARCHAR(150),
    @Descripcion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM ord.OrdenesMedicas WHERE IdOrden = @IdOrden)
    BEGIN
        RAISERROR('ORDEN_NO_EXISTE', 16, 1);
        RETURN;
    END

    INSERT INTO ord.DetalleOrden (IdOrden, NombreEstudio, Descripcion)
    VALUES (@IdOrden, @NombreEstudio, @Descripcion);

    SELECT IdDetalleOrden, IdOrden, NombreEstudio, Descripcion
    FROM ord.DetalleOrden
    WHERE IdDetalleOrden = SCOPE_IDENTITY();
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

    DECLARE
        @EstadoAnterior NVARCHAR(30),
        @RolUsuario INT;

    IF @NuevoEstado NOT IN ('SOLICITADA','EN_PROCESO','COMPLETADA','ENTREGADA')
    BEGIN
        RAISERROR('ESTADO_ORDEN_INVALIDO', 16, 1);
        RETURN;
    END

    BEGIN TRAN;

    SELECT @EstadoAnterior = Estado
    FROM ord.OrdenesMedicas WITH (UPDLOCK, HOLDLOCK)
    WHERE IdOrden = @IdOrden;

    IF @EstadoAnterior IS NULL
    BEGIN
        RAISERROR('ORDEN_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @RolUsuario = ISNULL(@RolCambiadoPor, IdRol)
    FROM seg.Usuarios
    WHERE IdUsuario = @CambiadoPor;

    UPDATE ord.OrdenesMedicas
    SET Estado = @NuevoEstado
    WHERE IdOrden = @IdOrden;

    INSERT INTO ord.HistorialEstadoOrden
    (
        IdOrden, EstadoAnterior, EstadoNuevo, CambiadoPor, RolCambiadoPor, Notas
    )
    VALUES
    (
        @IdOrden, @EstadoAnterior, @NuevoEstado, @CambiadoPor, @RolUsuario, @Notas
    );

    INSERT INTO aud.Auditoria (NombreEntidad, IdEntidad, Accion, IdUsuario, IdRol, AntesJson, DespuesJson, Motivo)
    VALUES (
        'ord.OrdenesMedicas',
        CONVERT(NVARCHAR(80), @IdOrden),
        'CAMBIAR_ESTADO',
        @CambiadoPor,
        @RolUsuario,
        CONCAT('{"Estado":"', @EstadoAnterior, '"}'),
        CONCAT('{"Estado":"', @NuevoEstado, '"}'),
        @Notas
    );

    SELECT
        o.IdOrden, o.IdConsulta, o.IdPaciente, o.IdMedico, o.IdTipoOrden,
        t.Nombre AS TipoOrden, o.Estado, o.SolicitadaEn, o.RolResponsableId, o.Notas
    FROM ord.OrdenesMedicas o
    INNER JOIN cat.TiposOrden t ON t.IdTipoOrden = o.IdTipoOrden
    WHERE o.IdOrden = @IdOrden;

    COMMIT TRAN;
END;
GO
