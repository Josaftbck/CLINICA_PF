USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Sedes WHERE Codigo = 'G2-SEDE')
BEGIN
    INSERT INTO cat.Sedes (Codigo, Nombre, Direccion, Telefono)
    VALUES ('G2-SEDE', 'Sede Gate G2', 'Datos de prueba Semana 4', '0000-0000');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Especialidades WHERE Codigo = 'G2-GEN')
BEGIN
    INSERT INTO cat.Especialidades (Codigo, Nombre)
    VALUES ('G2-GEN', 'Medicina General G2');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Servicios WHERE Codigo = 'G2-CONS')
BEGIN
    INSERT INTO cat.Servicios
    (
        IdEspecialidad, Codigo, Nombre, MinutosSlot,
        CapacidadDefault, RequiereConfirmacion
    )
    SELECT e.IdEspecialidad, 'G2-CONS', 'Consulta G2', 15, 20, 1
    FROM cat.Especialidades e
    WHERE e.Codigo = 'G2-GEN';
END;
GO

IF NOT EXISTS (SELECT 1 FROM pac.Pacientes WHERE CodigoPaciente = 'G2-PAC-0001')
BEGIN
    INSERT INTO pac.Pacientes
    (
        CodigoPaciente, DPIoDocumento, Nombres, Apellidos,
        FechaNacimiento, Sexo, Telefono, Correo, Direccion
    )
    VALUES
    (
        'G2-PAC-0001', 'G2-DPI-0001', 'Paciente G2', 'Prueba Ticket',
        '1990-01-01', 'M', '0000-0000', 'g2.paciente.1@clinica.local', 'Datos de prueba Semana 4'
    );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM age.SlotsCita s
    INNER JOIN cat.Sedes se ON se.IdSede = s.IdSede
    INNER JOIN cat.Servicios sv ON sv.IdServicio = s.IdServicio
    WHERE se.Codigo = 'G2-SEDE'
      AND sv.Codigo = 'G2-CONS'
      AND s.IdMedico IS NULL
      AND s.InicioSlot = '2030-01-16T08:00:00'
)
BEGIN
    INSERT INTO age.SlotsCita
    (
        IdSede, IdServicio, IdMedico, IdEstacion,
        InicioSlot, FinSlot, Capacidad,
        ConteoReservado, ConteoConfirmado, Estado
    )
    SELECT
        se.IdSede, sv.IdServicio, NULL, NULL,
        '2030-01-16T08:00:00', '2030-01-16T08:15:00', 20,
        0, 1, 'DISPONIBLE'
    FROM cat.Sedes se
    CROSS JOIN cat.Servicios sv
    WHERE se.Codigo = 'G2-SEDE'
      AND sv.Codigo = 'G2-CONS';
END;
GO

DECLARE
    @IdCita BIGINT,
    @IdPaciente BIGINT,
    @IdSede INT,
    @IdServicio INT,
    @IdEspecialidad INT,
    @IdSlot BIGINT;

SELECT @IdPaciente = IdPaciente FROM pac.Pacientes WHERE CodigoPaciente = 'G2-PAC-0001';
SELECT @IdSede = IdSede FROM cat.Sedes WHERE Codigo = 'G2-SEDE';
SELECT @IdServicio = IdServicio FROM cat.Servicios WHERE Codigo = 'G2-CONS';
SELECT @IdEspecialidad = IdEspecialidad FROM cat.Especialidades WHERE Codigo = 'G2-GEN';
SELECT @IdSlot = s.IdSlot
FROM age.SlotsCita s
WHERE s.IdSede = @IdSede
  AND s.IdServicio = @IdServicio
  AND s.IdMedico IS NULL
  AND s.InicioSlot = '2030-01-16T08:00:00';

SELECT @IdCita = IdCita
FROM age.Citas
WHERE CodigoCita = 'G2-CITA-0001';

IF @IdCita IS NULL
BEGIN
    INSERT INTO age.Citas
    (
        CodigoCita, IdPaciente, IdSede, IdServicio, IdEspecialidad,
        IdMedico, IdSlot, Estado, ConfirmadaEn, Canal
    )
    VALUES
    (
        'G2-CITA-0001', @IdPaciente, @IdSede, @IdServicio, @IdEspecialidad,
        NULL, @IdSlot, 'CONFIRMADA', SYSDATETIME(), 'G2_SEED'
    );

    SET @IdCita = SCOPE_IDENTITY();
END
ELSE
BEGIN
    UPDATE age.Citas
    SET Estado = 'CONFIRMADA',
        ConfirmadaEn = ISNULL(ConfirmadaEn, SYSDATETIME())
    WHERE IdCita = @IdCita;
END;
GO

DELETE h
FROM tur.HistorialEstadoTurno h
INNER JOIN tur.Turnos t ON t.IdTurno = h.IdTurno
INNER JOIN age.Citas c ON c.IdCita = t.IdCita
WHERE c.CodigoCita = 'G2-CITA-0001';
GO

DELETE s
FROM tur.SnapshotsPantallaCola s
INNER JOIN tur.Turnos t ON t.IdTurno = s.IdTurnoActual
INNER JOIN age.Citas c ON c.IdCita = t.IdCita
WHERE c.CodigoCita = 'G2-CITA-0001';
GO

DELETE t
FROM tur.Turnos t
INNER JOIN age.Citas c ON c.IdCita = t.IdCita
WHERE c.CodigoCita = 'G2-CITA-0001';
GO

SELECT
    'G2 listo' AS Estado,
    c.IdCita AS ID_CITA,
    c.IdPaciente AS ID_PACIENTE,
    c.IdSede AS ID_SEDE,
    c.IdServicio AS ID_SERVICIO,
    p.IdPrioridad AS ID_PRIORIDAD_NORMAL
FROM age.Citas c
CROSS JOIN cat.PrioridadesTurno p
WHERE c.CodigoCita = 'G2-CITA-0001'
  AND p.Codigo = 'NORMAL';
GO
