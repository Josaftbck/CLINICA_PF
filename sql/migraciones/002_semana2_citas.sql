USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE name = 'CK_SlotsCita_CapacidadConteos'
      AND parent_object_id = OBJECT_ID('age.SlotsCita')
)
BEGIN
    ALTER TABLE age.SlotsCita
    ADD CONSTRAINT CK_SlotsCita_CapacidadConteos
    CHECK (ConteoReservado + ConteoConfirmado <= Capacidad);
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

    DECLARE
        @Capacidad INT,
        @Reservadas INT,
        @Confirmadas INT,
        @ExpiraMinutos INT,
        @MaxCitas INT,
        @IdCita BIGINT;

    BEGIN TRAN;

    IF @IdempotencyKey IS NOT NULL AND EXISTS (
        SELECT 1 FROM age.Citas WHERE IdempotencyKey = @IdempotencyKey
    )
    BEGIN
        RAISERROR('IDEMPOTENCY_KEY_DUPLICADA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT
        @Capacidad = Capacidad,
        @Reservadas = ConteoReservado,
        @Confirmadas = ConteoConfirmado
    FROM age.SlotsCita WITH (UPDLOCK, HOLDLOCK)
    WHERE IdSlot = @IdSlot
      AND Estado = 'DISPONIBLE';

    IF @Capacidad IS NULL
    BEGIN
        RAISERROR('SLOT_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF (@Reservadas + @Confirmadas) >= @Capacidad
    BEGIN
        RAISERROR('SIN_CUPO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @MaxCitas = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD'
      AND Activo = 1;

    IF @MaxCitas IS NOT NULL AND (
        SELECT COUNT(1)
        FROM age.Citas WITH (UPDLOCK, HOLDLOCK)
        WHERE IdPaciente = @IdPaciente
          AND IdEspecialidad = @IdEspecialidad
          AND Estado IN ('PENDIENTE','CONFIRMADA')
    ) >= @MaxCitas
    BEGIN
        RAISERROR('MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @ExpiraMinutos = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'MINUTOS_EXPIRACION_CITA_PENDIENTE'
      AND Activo = 1;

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

    SET @IdCita = SCOPE_IDENTITY();

    UPDATE age.SlotsCita
    SET ConteoReservado = ConteoReservado + 1
    WHERE IdSlot = @IdSlot;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdCita, NULL, 'PENDIENTE', @CreadaPor, 'Reserva inicial');

    SELECT
        IdCita,
        CodigoCita,
        IdPaciente,
        IdSede,
        IdServicio,
        IdEspecialidad,
        IdMedico,
        IdSlot,
        Estado,
        ExpiraEn,
        IdCitaOrigen
    FROM age.Citas
    WHERE IdCita = @IdCita;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE age.sp_ConfirmarCita
    @IdCita BIGINT,
    @Usuario BIGINT = NULL,
    @Notas NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Estado NVARCHAR(30), @IdSlot BIGINT, @Capacidad INT, @Reservadas INT, @Confirmadas INT;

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

    SELECT @Capacidad = Capacidad, @Reservadas = ConteoReservado, @Confirmadas = ConteoConfirmado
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
    SET ConteoReservado = CASE WHEN ConteoReservado > 0 THEN ConteoReservado - 1 ELSE 0 END,
        ConteoConfirmado = ConteoConfirmado + 1
    WHERE IdSlot = @IdSlot;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdCita, 'PENDIENTE', 'CONFIRMADA', @Usuario, ISNULL(@Notas, 'Confirmacion de cita'));

    SELECT @IdCita AS IdCita, 'CONFIRMADA' AS Estado;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE age.sp_CancelarCita
    @IdCita BIGINT,
    @Usuario BIGINT = NULL,
    @Motivo NVARCHAR(250)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Estado NVARCHAR(30), @IdSlot BIGINT;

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

    IF @Estado NOT IN ('PENDIENTE','CONFIRMADA')
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_CANCELAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    UPDATE age.Citas
    SET Estado = 'CANCELADA',
        CanceladaEn = SYSDATETIME(),
        Motivo = @Motivo
    WHERE IdCita = @IdCita;

    UPDATE age.SlotsCita
    SET ConteoReservado = CASE WHEN @Estado = 'PENDIENTE' AND ConteoReservado > 0 THEN ConteoReservado - 1 ELSE ConteoReservado END,
        ConteoConfirmado = CASE WHEN @Estado = 'CONFIRMADA' AND ConteoConfirmado > 0 THEN ConteoConfirmado - 1 ELSE ConteoConfirmado END
    WHERE IdSlot = @IdSlot;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdCita, @Estado, 'CANCELADA', @Usuario, @Motivo);

    SELECT @IdCita AS IdCita, 'CANCELADA' AS Estado;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE age.sp_ReprogramarCita
    @IdCita BIGINT,
    @CodigoCitaNueva NVARCHAR(40),
    @IdSlotNuevo BIGINT,
    @IdSede INT = NULL,
    @IdServicio INT = NULL,
    @IdEspecialidad INT = NULL,
    @IdMedico BIGINT = NULL,
    @Canal NVARCHAR(30) = 'WEB',
    @Usuario BIGINT = NULL,
    @Motivo NVARCHAR(250) = NULL,
    @IdempotencyKey UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @EstadoOriginal NVARCHAR(30),
        @IdPaciente BIGINT,
        @IdSlotOriginal BIGINT,
        @InicioOriginal DATETIME2,
        @HorasMin INT,
        @Capacidad INT,
        @Reservadas INT,
        @Confirmadas INT,
        @ExpiraMinutos INT,
        @MaxCitas INT,
        @IdCitaNueva BIGINT;

    BEGIN TRAN;

    SELECT
        @EstadoOriginal = c.Estado,
        @IdPaciente = c.IdPaciente,
        @IdSlotOriginal = c.IdSlot,
        @IdSede = ISNULL(@IdSede, c.IdSede),
        @IdServicio = ISNULL(@IdServicio, c.IdServicio),
        @IdEspecialidad = ISNULL(@IdEspecialidad, c.IdEspecialidad),
        @IdMedico = COALESCE(@IdMedico, c.IdMedico),
        @InicioOriginal = s.InicioSlot
    FROM age.Citas c WITH (UPDLOCK, HOLDLOCK)
    INNER JOIN age.SlotsCita s WITH (UPDLOCK, HOLDLOCK) ON s.IdSlot = c.IdSlot
    WHERE c.IdCita = @IdCita;

    IF @EstadoOriginal IS NULL
    BEGIN
        RAISERROR('CITA_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @EstadoOriginal NOT IN ('PENDIENTE','CONFIRMADA')
    BEGIN
        RAISERROR('ESTADO_INVALIDO_PARA_REPROGRAMAR', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @HorasMin = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'HORAS_MIN_REPROGRAMAR'
      AND Activo = 1;

    IF DATEADD(HOUR, ISNULL(@HorasMin, 4), SYSDATETIME()) > @InicioOriginal
    BEGIN
        RAISERROR('VENTANA_REPROGRAMACION_CERRADA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF @IdempotencyKey IS NOT NULL AND EXISTS (
        SELECT 1 FROM age.Citas WHERE IdempotencyKey = @IdempotencyKey
    )
    BEGIN
        RAISERROR('IDEMPOTENCY_KEY_DUPLICADA', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT
        @Capacidad = Capacidad,
        @Reservadas = ConteoReservado,
        @Confirmadas = ConteoConfirmado
    FROM age.SlotsCita WITH (UPDLOCK, HOLDLOCK)
    WHERE IdSlot = @IdSlotNuevo
      AND Estado = 'DISPONIBLE';

    IF @Capacidad IS NULL
    BEGIN
        RAISERROR('SLOT_NO_EXISTE', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    IF (@Reservadas + @Confirmadas) >= @Capacidad
    BEGIN
        RAISERROR('SIN_CUPO', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @MaxCitas = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD'
      AND Activo = 1;

    IF @MaxCitas IS NOT NULL AND (
        SELECT COUNT(1)
        FROM age.Citas WITH (UPDLOCK, HOLDLOCK)
        WHERE IdPaciente = @IdPaciente
          AND IdEspecialidad = @IdEspecialidad
          AND Estado IN ('PENDIENTE','CONFIRMADA')
          AND IdCita <> @IdCita
    ) >= @MaxCitas
    BEGIN
        RAISERROR('MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD', 16, 1);
        ROLLBACK TRAN;
        RETURN;
    END

    SELECT @ExpiraMinutos = TRY_CAST(Valor AS INT)
    FROM cfg.ParametrosSistema
    WHERE Codigo = 'MINUTOS_EXPIRACION_CITA_PENDIENTE'
      AND Activo = 1;

    UPDATE age.Citas
    SET Estado = 'REPROGRAMADA',
        Motivo = @Motivo
    WHERE IdCita = @IdCita;

    UPDATE age.SlotsCita
    SET ConteoReservado = CASE WHEN @EstadoOriginal = 'PENDIENTE' AND ConteoReservado > 0 THEN ConteoReservado - 1 ELSE ConteoReservado END,
        ConteoConfirmado = CASE WHEN @EstadoOriginal = 'CONFIRMADA' AND ConteoConfirmado > 0 THEN ConteoConfirmado - 1 ELSE ConteoConfirmado END
    WHERE IdSlot = @IdSlotOriginal;

    INSERT INTO age.Citas
    (
        CodigoCita, IdPaciente, IdSede, IdServicio, IdEspecialidad,
        IdMedico, IdSlot, Estado, ExpiraEn, Canal, IdCitaOrigen, Motivo,
        CreadaPor, IdempotencyKey
    )
    VALUES
    (
        @CodigoCitaNueva, @IdPaciente, @IdSede, @IdServicio, @IdEspecialidad,
        @IdMedico, @IdSlotNuevo, 'PENDIENTE',
        DATEADD(MINUTE, ISNULL(@ExpiraMinutos,15), SYSDATETIME()),
        @Canal, @IdCita, @Motivo, @Usuario, @IdempotencyKey
    );

    SET @IdCitaNueva = SCOPE_IDENTITY();

    UPDATE age.SlotsCita
    SET ConteoReservado = ConteoReservado + 1
    WHERE IdSlot = @IdSlotNuevo;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdCita, @EstadoOriginal, 'REPROGRAMADA', @Usuario, @Motivo);

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    VALUES (@IdCitaNueva, NULL, 'PENDIENTE', @Usuario, 'Cita creada por reprogramacion');

    SELECT
        @IdCita AS IdCitaOriginal,
        'REPROGRAMADA' AS EstadoOriginal,
        IdCita,
        CodigoCita,
        IdPaciente,
        IdSede,
        IdServicio,
        IdEspecialidad,
        IdMedico,
        IdSlot,
        Estado,
        ExpiraEn,
        IdCitaOrigen
    FROM age.Citas
    WHERE IdCita = @IdCitaNueva;

    COMMIT TRAN;
END;
GO

CREATE OR ALTER PROCEDURE age.sp_ExpirarCitasPendientes
    @Usuario BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Expiradas TABLE (IdCita BIGINT, IdSlot BIGINT);

    BEGIN TRAN;

    UPDATE c
    SET Estado = 'EXPIRADA'
    OUTPUT inserted.IdCita, inserted.IdSlot INTO @Expiradas
    FROM age.Citas c WITH (UPDLOCK, HOLDLOCK)
    WHERE c.Estado = 'PENDIENTE'
      AND c.ExpiraEn IS NOT NULL
      AND c.ExpiraEn <= SYSDATETIME();

    UPDATE s
    SET ConteoReservado = CASE
        WHEN s.ConteoReservado >= x.Total THEN s.ConteoReservado - x.Total
        ELSE 0
    END
    FROM age.SlotsCita s
    INNER JOIN (
        SELECT IdSlot, COUNT(1) AS Total
        FROM @Expiradas
        GROUP BY IdSlot
    ) x ON x.IdSlot = s.IdSlot;

    INSERT INTO age.HistorialEstadoCita (IdCita, EstadoAnterior, EstadoNuevo, CambiadoPor, Notas)
    SELECT IdCita, 'PENDIENTE', 'EXPIRADA', @Usuario, 'Expiracion automatica de cita pendiente'
    FROM @Expiradas;

    SELECT COUNT(1) AS CitasExpiradas FROM @Expiradas;

    COMMIT TRAN;
END;
GO
