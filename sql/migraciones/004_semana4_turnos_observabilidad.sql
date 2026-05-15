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

    DECLARE @IdTurno BIGINT, @EsEspecial BIT, @CuotaActualizada INT;

    BEGIN TRAN;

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

    IF @EsEspecial = 1 AND (@AutorizadoEspecialPor IS NULL OR NULLIF(LTRIM(RTRIM(@MotivoEspecial)), '') IS NULL)
    BEGIN
        RAISERROR('TURNO_ESPECIAL_REQUIERE_AUTORIZACION', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EsEspecial = 1
    BEGIN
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
        SELECT 1 FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK) WHERE IdempotencyKey = @IdempotencyKey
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

    SET @IdTurno = SCOPE_IDENTITY();

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdTurno, NULL, 'EN_COLA', @Usuario, 'Turno generado');

    SELECT
        t.IdTurno,
        t.NumeroTurno,
        t.IdCita,
        t.IdPaciente,
        CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
        t.IdSede,
        se.Nombre AS Sede,
        t.IdServicio,
        sv.Nombre AS Servicio,
        t.IdEstacion,
        es.Nombre AS Estacion,
        t.IdPrioridad,
        pr.Nombre AS Prioridad,
        t.Estado,
        t.EmitidoEn,
        t.LlamadoEn,
        t.EnAtencionEn,
        t.FinalizadoEn,
        t.NoShowEn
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

    DECLARE @IdTurno BIGINT;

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

    SELECT
        t.IdTurno,
        t.NumeroTurno,
        t.IdCita,
        t.IdPaciente,
        CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
        t.IdSede,
        se.Nombre AS Sede,
        t.IdServicio,
        sv.Nombre AS Servicio,
        t.IdEstacion,
        es.Nombre AS Estacion,
        t.IdPrioridad,
        pr.Nombre AS Prioridad,
        t.Estado,
        t.EmitidoEn,
        t.LlamadoEn,
        t.EnAtencionEn,
        t.FinalizadoEn,
        t.NoShowEn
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

    IF @EstadoActual NOT IN ('LLAMADO','EN_ATENCION') OR @EstadoFinal NOT IN ('FINALIZADO','NO_SHOW','CANCELADO')
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_FINALIZAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE tur.Turnos
    SET Estado = @EstadoFinal,
        FinalizadoEn = CASE WHEN @EstadoFinal = 'FINALIZADO' THEN SYSDATETIME() ELSE FinalizadoEn END,
        NoShowEn = CASE WHEN @EstadoFinal = 'NO_SHOW' THEN SYSDATETIME() ELSE NoShowEn END
    WHERE IdTurno = @IdTurno;

    INSERT INTO tur.HistorialEstadoTurno (IdTurno, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdTurno, @EstadoActual, @EstadoFinal, @Usuario, ISNULL(@Notas, 'Cierre de turno'));

    SELECT @IdTurno AS IdTurno, @EstadoFinal AS Estado;

    COMMIT TRAN;
END;
GO
