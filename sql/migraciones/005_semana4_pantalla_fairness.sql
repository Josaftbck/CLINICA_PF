USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM cfg.ParametrosSistema WHERE Codigo = 'FAIRNESS_PRIORITARIOS_POR_NORMAL')
BEGIN
    INSERT INTO cfg.ParametrosSistema (Codigo, Valor, TipoDato, Descripcion)
    VALUES ('FAIRNESS_PRIORITARIOS_POR_NORMAL', '3', 'INT', 'Cantidad maxima de prioritarios antes de forzar un turno normal');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cfg.ParametrosSistema WHERE Codigo = 'MINUTOS_NO_SHOW_TURNO')
BEGIN
    INSERT INTO cfg.ParametrosSistema (Codigo, Valor, TipoDato, Descripcion)
    VALUES ('MINUTOS_NO_SHOW_TURNO', '5', 'INT', 'Minutos de espera para marcar un turno llamado como no-show');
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

    DECLARE @IdTurno BIGINT, @EsEspecial BIT, @CuotaActualizada INT, @RolAutorizador NVARCHAR(50);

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

    IF @IdCita IS NOT NULL AND EXISTS (
        SELECT 1 FROM tur.Turnos WITH (UPDLOCK, HOLDLOCK)
        WHERE IdCita = @IdCita AND Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
    )
    BEGIN
        RAISERROR('TICKET_DUPLICADO', 16, 1);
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
    WHERE IdTurno = @IdTurno;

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
    VALUES (@IdTurno, 'EN_COLA', 'LLAMADO', @Usuario, 'Llamado del siguiente turno con fairness base');

    INSERT INTO tur.SnapshotsPantallaCola (IdSede, IdServicio, IdEstacion, IdTurnoActual)
    VALUES (@IdSede, @IdServicio, @IdEstacion, @IdTurno);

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

CREATE OR ALTER PROCEDURE tur.sp_ObtenerPantallaCola
    @IdSede INT,
    @IdServicio INT,
    @IdEstacion INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Actual AS (
        SELECT TOP 1
            t.IdTurno, t.NumeroTurno, t.Estado, t.LlamadoEn,
            t.IdSede, se.Nombre AS Sede,
            t.IdServicio, sv.Nombre AS Servicio,
            t.IdEstacion, es.Nombre AS Estacion,
            pr.Nombre AS Prioridad
        FROM tur.Turnos t
        INNER JOIN cat.Sedes se ON se.IdSede = t.IdSede
        INNER JOIN cat.Servicios sv ON sv.IdServicio = t.IdServicio
        INNER JOIN cat.PrioridadesTurno pr ON pr.IdPrioridad = t.IdPrioridad
        LEFT JOIN cat.Estaciones es ON es.IdEstacion = t.IdEstacion
        WHERE t.IdSede = @IdSede
          AND t.IdServicio = @IdServicio
          AND ((@IdEstacion IS NULL AND t.IdEstacion IS NULL) OR t.IdEstacion = @IdEstacion)
          AND t.Estado IN ('LLAMADO','EN_ATENCION')
        ORDER BY t.LlamadoEn DESC, t.IdTurno DESC
    )
    SELECT * FROM Actual;

    SELECT TOP 5
        t.IdTurno, t.NumeroTurno, t.Estado, t.EmitidoEn,
        t.IdSede, se.Nombre AS Sede,
        t.IdServicio, sv.Nombre AS Servicio,
        t.IdEstacion, es.Nombre AS Estacion,
        pr.Nombre AS Prioridad,
        pr.OrdenPrioridad
    FROM tur.Turnos t
    INNER JOIN cat.Sedes se ON se.IdSede = t.IdSede
    INNER JOIN cat.Servicios sv ON sv.IdServicio = t.IdServicio
    INNER JOIN cat.PrioridadesTurno pr ON pr.IdPrioridad = t.IdPrioridad
    LEFT JOIN cat.Estaciones es ON es.IdEstacion = t.IdEstacion
    WHERE t.IdSede = @IdSede
      AND t.IdServicio = @IdServicio
      AND ((@IdEstacion IS NULL AND t.IdEstacion IS NULL) OR t.IdEstacion = @IdEstacion)
      AND t.Estado = 'EN_COLA'
    ORDER BY pr.OrdenPrioridad ASC, t.EmitidoEn ASC;
END;
GO
