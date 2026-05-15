USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET NOCOUNT ON;
GO

DECLARE @IdSlot BIGINT;

SELECT @IdSlot = s.IdSlot
FROM age.SlotsCita s
INNER JOIN cat.Sedes se ON se.IdSede = s.IdSede
INNER JOIN cat.Servicios sv ON sv.IdServicio = s.IdServicio
WHERE se.Codigo = 'G1-SEDE'
  AND sv.Codigo = 'G1-CONS'
  AND s.IdMedico IS NULL
  AND s.InicioSlot = '2030-01-15T08:00:00';

IF @IdSlot IS NOT NULL
BEGIN
    DELETE h
    FROM age.HistorialEstadoCita h
    INNER JOIN age.Citas c ON c.IdCita = h.IdCita
    WHERE c.IdSlot = @IdSlot;

    DELETE FROM age.Citas
    WHERE IdSlot = @IdSlot;

    UPDATE age.SlotsCita
    SET ConteoReservado = 0,
        ConteoConfirmado = 0,
        Capacidad = 20,
        Estado = 'DISPONIBLE'
    WHERE IdSlot = @IdSlot;
END;
GO

SELECT
    'G1 reiniciado' AS Estado,
    s.IdSlot AS ID_SLOT,
    s.Capacidad AS CAPACIDAD_SLOT,
    s.ConteoReservado AS RESERVADAS,
    s.ConteoConfirmado AS CONFIRMADAS
FROM age.SlotsCita s
INNER JOIN cat.Sedes se ON se.IdSede = s.IdSede
INNER JOIN cat.Servicios sv ON sv.IdServicio = s.IdServicio
WHERE se.Codigo = 'G1-SEDE'
  AND sv.Codigo = 'G1-CONS'
  AND s.IdMedico IS NULL
  AND s.InicioSlot = '2030-01-15T08:00:00';
GO
