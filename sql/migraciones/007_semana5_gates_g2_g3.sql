USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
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

    DECLARE
        @IdTurno BIGINT,
        @EsEspecial BIT,
        @CuotaActualizada INT,
        @RolAutorizador NVARCHAR(50),
        @EstadoCita NVARCHAR(30),
        @CitaPaciente BIGINT,
        @CitaSede INT,
        @CitaServicio INT;

    BEGIN TRAN;

    IF @IdCita IS NOT NULL
    BEGIN
        SELECT
            @EstadoCita = Estado,
            @CitaPaciente = IdPaciente,
            @CitaSede = IdSede,
            @CitaServicio = IdServicio
        FROM age.Citas WITH (UPDLOCK, HOLDLOCK)
        WHERE IdCita = @IdCita;

        IF @EstadoCita IS NULL
        BEGIN
            RAISERROR('CITA_NO_EXISTE', 16, 1);
            ROLLBACK TRAN;
            RETURN;
        END

        IF @EstadoCita <> 'CONFIRMADA'
        BEGIN
            RAISERROR('CITA_NO_CONFIRMADA', 16, 1);
            ROLLBACK TRAN;
            RETURN;
        END

        IF @CitaPaciente <> @IdPaciente OR @CitaSede <> @IdSede OR @CitaServicio <> @IdServicio
        BEGIN
            RAISERROR('CITA_NO_COINCIDE_CON_TURNO', 16, 1);
            ROLLBACK TRAN;
            RETURN;
        END

        IF EXISTS (
            SELECT 1
            FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
            WHERE IdCita = @IdCita
              AND Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
        )
        BEGIN
            RAISERROR('TICKET_DUPLICADO', 16, 1);
            ROLLBACK TRAN;
            RETURN;
        END
    END

    IF EXISTS (SELECT 1 FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK) WHERE NumeroTurno = @NumeroTurno)
    BEGIN
        RAISERROR('NUMERO_TURNO_DUPLICADO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @IdempotencyKey IS NOT NULL AND EXISTS (
        SELECT 1 FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK) WHERE IdempotencyKey = @IdempotencyKey
    )
    BEGIN
        RAISERROR('IDEMPOTENCY_KEY_DUPLICADA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @EsEspecial = EsEspecial
    FROM cat.PrioridadesTurno WITH (UPDLOCK, HOLDLOCK)
    WHERE IdPrioridad = @IdPrioridad
      AND Activo = 1;

    IF @EsEspecial IS NULL
    BEGIN
        RAISERROR('PRIORIDAD_NO_VALIDA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EsEspecial = 1
    BEGIN
        SELECT @RolAutorizador = r.Codigo
        FROM seg.Usuarios u
        INNER JOIN seg.Roles r ON r.IdRol = u.IdRol
        WHERE u.IdUsuario = @AutorizadoEspecialPor
          AND u.Activo = 1
          AND r.Activo = 1;

        IF @RolAutorizador NOT IN ('SUPERVISOR','ADMIN') OR NULLIF(LTRIM(RTRIM(@MotivoEspecial)), '') IS NULL
        BEGIN
            RAISERROR('TURNO_ESPECIAL_REQUIERE_AUTORIZACION', 16, 1);
            ROLLBACK TRAN;
            RETURN;
        END

        UPDATE tur.CuotaTurnoEspecial
        SET UsadosEspeciales = UsadosEspeciales + 1
        WHERE IdSede = @IdSede
          AND IdServicio = @IdServicio
          AND FechaCuota = CAST(SYSDATETIME() AS DATE)
          AND UsadosEspeciales < MaximoEspeciales;

        SET @CuotaActualizada = @@ROWCOUNT;

        IF EXISTS (
            SELECT 1
            FROM tur.CuotaTurnoEspecial
            WHERE IdSede = @IdSede
              AND IdServicio = @IdServicio
              AND FechaCuota = CAST(SYSDATETIME() AS DATE)
        ) AND @CuotaActualizada = 0
        BEGIN
            RAISERROR('CUOTA_ESPECIAL_AGOTADA', 16, 1);
            ROLLBACK TRAN;
            RETURN;
        END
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

    SET @IdTurno = SCOPE_IDENTITY();

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdTurno, NULL, 'EN_COLA', @Usuario, 'Turno generado desde Semana 5');

    SELECT
        t.IdTurno, t.NumeroTurno, t.IdCita, t.IdPaciente,
        CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
        t.IdSede, se.Nombre AS Sede, t.IdServicio, sv.Nombre AS Servicio,
        t.IdEstacion, es.Nombre AS Estacion, t.IdPrioridad, pr.Nombre AS Prioridad,
        t.Estado, t.EmitidoEn, t.LlamadoEn, t.EnAtencionEn, t.FinalizadoEn, t.NoShowEn
    FROM tur.Turnos t
    INNER JOIN pac.Pacientes p ON p.IdPaciente = t.IdPaciente
    INNER JOIN cat.Sedes se ON se.IdSede = t.IdSede
    INNER JOIN cat.Servicios sv ON sv.IdServicio = t.IdServicio
    INNER JOIN cat.PrioridadesTurno pr ON pr.IdPrioridad = t.IdPrioridad
    LEFT JOIN cat.Estaciones es ON es.IdEstacion = t.IdEstacion
    WHERE t.IdTurno = @IdTurno;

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

    DECLARE
        @IdTurno BIGINT,
        @CodigoPrioridad NVARCHAR(30),
        @FairnessK INT,
        @ConteoPrioritarios INT,
        @ConteoNormales INT,
        @DebeForzarNormal BIT = 0;

    BEGIN TRAN;

    IF EXISTS (
        SELECT 1
        FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
        WHERE IdSede = @IdSede
          AND IdServicio = @IdServicio
          AND ((@IdEstacion IS NULL AND IdEstacion IS NULL) OR IdEstacion = @IdEstacion)
          AND Estado IN ('LLAMADO','EN_ATENCION')
    )
    BEGIN
        RAISERROR('TURNO_EN_ATENCION_EXISTENTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @FairnessK = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'FAIRNESS_PRIORITARIOS_POR_NORMAL'
      AND Activo = 1;

    SET @FairnessK = ISNULL(NULLIF(@FairnessK, 0), 3);

    IF NOT EXISTS (
        SELECT 1
        FROM tur.ContadoresFairnessCola WITH (UPDLOCK, HOLDLOCK)
        WHERE IdSede = @IdSede
          AND IdServicio = @IdServicio
          AND ((@IdEstacion IS NULL AND IdEstacion IS NULL) OR IdEstacion = @IdEstacion)
          AND FechaTrabajo = CAST(SYSDATETIME() AS DATE)
    )
    BEGIN
        INSERT INTO tur.ContadoresFairnessCola (IdSede, IdServicio, IdEstacion, FechaTrabajo)
        VALUES (@IdSede, @IdServicio, @IdEstacion, CAST(SYSDATETIME() AS DATE));
    END

    SELECT
        @ConteoPrioritarios = ConteoPrioritarios,
        @ConteoNormales = ConteoNormales
    FROM tur.ContadoresFairnessCola WITH (UPDLOCK, HOLDLOCK)
    WHERE IdSede = @IdSede
      AND IdServicio = @IdServicio
      AND ((@IdEstacion IS NULL AND IdEstacion IS NULL) OR IdEstacion = @IdEstacion)
      AND FechaTrabajo = CAST(SYSDATETIME() AS DATE);

    IF @ConteoPrioritarios >= @FairnessK AND EXISTS (
        SELECT 1
        FROM tur.Turnos t
        INNER JOIN cat.PrioridadesTurno p ON p.IdPrioridad = t.IdPrioridad
        WHERE t.IdSede = @IdSede
          AND t.IdServicio = @IdServicio
          AND ((@IdEstacion IS NULL AND t.IdEstacion IS NULL) OR t.IdEstacion = @IdEstacion)
          AND t.Estado = 'EN_COLA'
          AND p.Codigo = 'NORMAL'
    )
    BEGIN
        SET @DebeForzarNormal = 1;
    END

    ;WITH Siguiente AS (
        SELECT TOP 1 T.IdTurno, P.Codigo AS CodigoPrioridad
        FROM tur.Turnos T WITH (UPDLOCK, READPAST, ROWLOCK)
        INNER JOIN cat.PrioridadesTurno P ON P.IdPrioridad = T.IdPrioridad
        WHERE T.IdSede = @IdSede
          AND T.IdServicio = @IdServicio
          AND ((@IdEstacion IS NULL AND T.IdEstacion IS NULL) OR T.IdEstacion = @IdEstacion)
          AND T.Estado = 'EN_COLA'
          AND (
              @DebeForzarNormal = 0
              OR P.Codigo = 'NORMAL'
              OR P.Codigo = 'ESPECIAL'
          )
        ORDER BY
            CASE WHEN P.Codigo = 'ESPECIAL' THEN 0 ELSE 1 END,
            CASE WHEN @DebeForzarNormal = 1 AND P.Codigo = 'NORMAL' THEN 0 ELSE P.OrdenPrioridad END,
            T.EmitidoEn ASC
    )
    SELECT @IdTurno = IdTurno, @CodigoPrioridad = CodigoPrioridad FROM Siguiente;

    IF @IdTurno IS NULL
    BEGIN
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE tur.Turnos
    SET Estado = 'LLAMADO',
        LlamadoEn = SYSDATETIME(),
        LlamadoPor = @Usuario
    WHERE IdTurno = @IdTurno
      AND Estado = 'EN_COLA';

    IF @@ROWCOUNT <> 1
    BEGIN
        RAISERROR('TURNO_YA_TOMADO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE tur.ContadoresFairnessCola
    SET ConteoPrioritarios = CASE
            WHEN @CodigoPrioridad = 'NORMAL' THEN 0
            WHEN @CodigoPrioridad = 'ESPECIAL' THEN ConteoPrioritarios
            ELSE ConteoPrioritarios + 1
        END,
        ConteoNormales = CASE WHEN @CodigoPrioridad = 'NORMAL' THEN ConteoNormales + 1 ELSE ConteoNormales END,
        UltimoReset = CASE WHEN @CodigoPrioridad = 'NORMAL' THEN SYSDATETIME() ELSE UltimoReset END
    WHERE IdSede = @IdSede
      AND IdServicio = @IdServicio
      AND ((@IdEstacion IS NULL AND IdEstacion IS NULL) OR IdEstacion = @IdEstacion)
      AND FechaTrabajo = CAST(SYSDATETIME() AS DATE);

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdTurno, 'EN_COLA', 'LLAMADO', @Usuario, 'Llamado del siguiente turno Semana 5');

    INSERT INTO tur.SnapshotsPantallaCola (IdSede, IdServicio, IdEstacion, IdTurnoActual)
    VALUES (@IdSede, @IdServicio, @IdEstacion, @IdTurno);

    SELECT
        t.IdTurno, t.NumeroTurno, t.IdCita, t.IdPaciente,
        CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
        t.IdSede, se.Nombre AS Sede, t.IdServicio, sv.Nombre AS Servicio,
        t.IdEstacion, es.Nombre AS Estacion, t.IdPrioridad, pr.Nombre AS Prioridad,
        t.Estado, t.EmitidoEn, t.EnAtencionEn, t.LlamadoEn, t.FinalizadoEn, t.NoShowEn
    FROM tur.Turnos t
    INNER JOIN pac.Pacientes p ON p.IdPaciente = t.IdPaciente
    INNER JOIN cat.Sedes se ON se.IdSede = t.IdSede
    INNER JOIN cat.Servicios sv ON sv.IdServicio = t.IdServicio
    INNER JOIN cat.PrioridadesTurno pr ON pr.IdPrioridad = t.IdPrioridad
    LEFT JOIN cat.Estaciones es ON es.IdEstacion = t.IdEstacion
    WHERE t.IdTurno = @IdTurno;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE tur.sp_FinalizarTurno
    @IdTurno BIGINT,
    @EstadoFinal NVARCHAR(30) = 'FINALIZADO',
    @Usuario BIGINT = NULL,
    @Notas NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EstadoActual NVARCHAR(30);

    BEGIN TRAN;

    SELECT @EstadoActual = Estado
    FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
    WHERE IdTurno = @IdTurno;

    IF @EstadoActual IS NULL
    BEGIN
        RAISERROR('TURNO_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EstadoFinal NOT IN ('FINALIZADO','NO_SHOW','CANCELADO')
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_FINALIZAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EstadoFinal IN ('FINALIZADO','NO_SHOW') AND @EstadoActual NOT IN ('LLAMADO','EN_ATENCION')
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_FINALIZAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EstadoFinal = 'CANCELADO' AND @EstadoActual NOT IN ('EN_COLA','LLAMADO','EN_ATENCION')
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_FINALIZAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE tur.Turnos
    SET Estado = @EstadoFinal,
        FinalizadoEn = CASE WHEN @EstadoFinal IN ('FINALIZADO','CANCELADO') THEN SYSDATETIME() ELSE FinalizadoEn END,
        NoShowEn = CASE WHEN @EstadoFinal = 'NO_SHOW' THEN SYSDATETIME() ELSE NoShowEn END
    WHERE IdTurno = @IdTurno
      AND Estado = @EstadoActual;

    IF @@ROWCOUNT <> 1
    BEGIN
        RAISERROR('TURNO_YA_TOMADO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdTurno, @EstadoActual, @EstadoFinal, @Usuario, ISNULL(@Notas, 'Cierre de turno Semana 5'));

    SELECT @IdTurno AS IdTurno, @EstadoFinal AS Estado;

    COMMIT TRAN;
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Sedes WHERE Codigo = 'G3-SEDE')
BEGIN
    INSERT INTO cat.Sedes (Codigo, Nombre, Direccion, Telefono)
    VALUES ('G3-SEDE', 'Sede Gate G3', 'Datos de prueba Semana 5', '0000-0000');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Especialidades WHERE Codigo = 'G3-GEN')
BEGIN
    INSERT INTO cat.Especialidades (Codigo, Nombre)
    VALUES ('G3-GEN', 'Medicina General G3');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Servicios WHERE Codigo = 'G3-CONS')
BEGIN
    INSERT INTO cat.Servicios (IdEspecialidad, Codigo, Nombre, MinutosSlot, CapacidadDefault, RequiereConfirmacion)
    SELECT IdEspecialidad, 'G3-CONS', 'Consulta G3', 15, 250, 1
    FROM cat.Especialidades
    WHERE Codigo = 'G3-GEN';
END;
GO

DECLARE
    @IdSede INT,
    @IdServicio INT,
    @IdEspecialidad INT,
    @IdPrioridad INT,
    @IdSlot BIGINT,
    @I INT = 1,
    @CodigoPaciente NVARCHAR(30),
    @CodigoCita NVARCHAR(40),
    @IdPaciente BIGINT,
    @IdCita BIGINT,
    @IdTurnoSeed BIGINT;

SELECT @IdSede = IdSede FROM cat.Sedes WHERE Codigo = 'G3-SEDE';
SELECT @IdServicio = IdServicio FROM cat.Servicios WHERE Codigo = 'G3-CONS';
SELECT @IdEspecialidad = IdEspecialidad FROM cat.Especialidades WHERE Codigo = 'G3-GEN';
SELECT @IdPrioridad = IdPrioridad FROM cat.PrioridadesTurno WHERE Codigo = 'NORMAL';

IF NOT EXISTS (
    SELECT 1
    FROM age.SlotsCita
    WHERE IdSede = @IdSede
      AND IdServicio = @IdServicio
      AND IdMedico IS NULL
      AND InicioSlot = '2030-01-17T08:00:00'
)
BEGIN
    INSERT INTO age.SlotsCita
    (
        IdSede, IdServicio, IdMedico, IdEstacion,
        InicioSlot, FinSlot, Capacidad,
        ConteoReservado, ConteoConfirmado, Estado
    )
    VALUES
    (
        @IdSede, @IdServicio, NULL, NULL,
        '2030-01-17T08:00:00', '2030-01-17T08:15:00', 250,
        0, 200, 'DISPONIBLE'
    );
END;

SELECT @IdSlot = IdSlot
FROM age.SlotsCita
WHERE IdSede = @IdSede
  AND IdServicio = @IdServicio
  AND IdMedico IS NULL
  AND InicioSlot = '2030-01-17T08:00:00';

DELETE s
FROM tur.SnapshotsPantallaCola s
WHERE s.IdSede = @IdSede
  AND s.IdServicio = @IdServicio
  AND s.IdEstacion IS NULL;

DELETE h
FROM tur.HistorialEstadoTurno h
INNER JOIN tur.Turnos t ON t.IdTurno = h.IdTurno
WHERE t.NumeroTurno LIKE 'G3-%';

DELETE FROM tur.Turnos
WHERE NumeroTurno LIKE 'G3-%';

DELETE FROM tur.ContadoresFairnessCola
WHERE IdSede = @IdSede
  AND IdServicio = @IdServicio
  AND IdEstacion IS NULL
  AND FechaTrabajo = CAST(SYSDATETIME() AS DATE);

WHILE @I <= 200
BEGIN
    SET @CodigoPaciente = CONCAT('G3-PAC-', RIGHT(CONCAT('0000', @I), 4));
    SET @CodigoCita = CONCAT('G3-CITA-', RIGHT(CONCAT('0000', @I), 4));
    SET @IdPaciente = NULL;
    SET @IdCita = NULL;
    SET @IdTurnoSeed = NULL;

    IF NOT EXISTS (SELECT 1 FROM pac.Pacientes WHERE CodigoPaciente = @CodigoPaciente)
    BEGIN
        INSERT INTO pac.Pacientes
        (
            CodigoPaciente, DPIoDocumento, Nombres, Apellidos,
            FechaNacimiento, Sexo, Telefono, Correo, Direccion
        )
        VALUES
        (
            @CodigoPaciente, CONCAT('G3-DPI-', RIGHT(CONCAT('0000', @I), 4)),
            'Paciente G3', CONCAT('Prueba ', RIGHT(CONCAT('0000', @I), 4)),
            '1990-01-01', 'M', '0000-0000',
            CONCAT('g3.paciente.', @I, '@clinica.local'), 'Datos de prueba Semana 5'
        );
    END

    SELECT @IdPaciente = IdPaciente FROM pac.Pacientes WHERE CodigoPaciente = @CodigoPaciente;
    SELECT @IdCita = IdCita FROM age.Citas WHERE CodigoCita = @CodigoCita;

    IF @IdCita IS NULL
    BEGIN
        INSERT INTO age.Citas
        (
            CodigoCita, IdPaciente, IdSede, IdServicio, IdEspecialidad,
            IdMedico, IdSlot, Estado, ConfirmadaEn, Canal
        )
        VALUES
        (
            @CodigoCita, @IdPaciente, @IdSede, @IdServicio, @IdEspecialidad,
            NULL, @IdSlot, 'CONFIRMADA', SYSDATETIME(), 'G3_SEED'
        );

        SET @IdCita = SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        UPDATE age.Citas
        SET Estado = 'CONFIRMADA',
            ConfirmadaEn = ISNULL(ConfirmadaEn, SYSDATETIME())
        WHERE IdCita = @IdCita;
    END

    INSERT INTO tur.Turnos
    (
        NumeroTurno, IdCita, IdPaciente, IdSede, IdServicio,
        IdEstacion, IdPrioridad, Estado
    )
    VALUES
    (
        CONCAT('G3-', RIGHT(CONCAT('0000', @I), 4)),
        @IdCita, @IdPaciente, @IdSede, @IdServicio,
        NULL, @IdPrioridad, 'EN_COLA'
    );

    SET @IdTurnoSeed = SCOPE_IDENTITY();

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, Notas)
    VALUES (@IdTurnoSeed, NULL, 'EN_COLA', 'Seed Gate G3 Semana 5');

    SET @I = @I + 1;
END;

SELECT
    'G3 listo' AS Estado,
    @IdSede AS ID_SEDE,
    @IdServicio AS ID_SERVICIO,
    COUNT(1) AS TURNOS_EN_COLA
FROM tur.Turnos
WHERE NumeroTurno LIKE 'G3-%'
  AND Estado = 'EN_COLA';
GO
