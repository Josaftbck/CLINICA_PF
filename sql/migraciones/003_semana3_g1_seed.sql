USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'UX_Citas_PacienteSlotActivo'
      AND object_id = OBJECT_ID('age.Citas')
)
BEGIN
    CREATE UNIQUE INDEX UX_Citas_PacienteSlotActivo
    ON age.Citas (IdPaciente, IdSlot)
    WHERE Estado IN ('PENDIENTE', 'CONFIRMADA');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Sedes WHERE Codigo = 'G1-SEDE')
BEGIN
    INSERT INTO cat.Sedes (Codigo, Nombre, Direccion, Telefono)
    VALUES ('G1-SEDE', 'Sede Gate G1', 'Datos de prueba Semana 3', '0000-0000');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Especialidades WHERE Codigo = 'G1-GEN')
BEGIN
    INSERT INTO cat.Especialidades (Codigo, Nombre)
    VALUES ('G1-GEN', 'Medicina General G1');
END;
GO

IF NOT EXISTS (SELECT 1 FROM cat.Servicios WHERE Codigo = 'G1-CONS')
BEGIN
    INSERT INTO cat.Servicios
    (
        IdEspecialidad, Codigo, Nombre, MinutosSlot,
        CapacidadDefault, RequiereConfirmacion
    )
    SELECT
        e.IdEspecialidad, 'G1-CONS', 'Consulta G1',
        15, 20, 1
    FROM cat.Especialidades e
    WHERE e.Codigo = 'G1-GEN';
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM age.SlotsCita s
    INNER JOIN cat.Sedes se ON se.IdSede = s.IdSede
    INNER JOIN cat.Servicios sv ON sv.IdServicio = s.IdServicio
    WHERE se.Codigo = 'G1-SEDE'
      AND sv.Codigo = 'G1-CONS'
      AND s.IdMedico IS NULL
      AND s.InicioSlot = '2030-01-15T08:00:00'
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
        '2030-01-15T08:00:00', '2030-01-15T08:15:00', 20,
        0, 0, 'DISPONIBLE'
    FROM cat.Sedes se
    CROSS JOIN cat.Servicios sv
    WHERE se.Codigo = 'G1-SEDE'
      AND sv.Codigo = 'G1-CONS';
END;
GO

UPDATE s
SET Capacidad = 20,
    ConteoReservado = (
        SELECT COUNT(1)
        FROM age.Citas c
        WHERE c.IdSlot = s.IdSlot
          AND c.Estado = 'PENDIENTE'
    ),
    ConteoConfirmado = (
        SELECT COUNT(1)
        FROM age.Citas c
        WHERE c.IdSlot = s.IdSlot
          AND c.Estado = 'CONFIRMADA'
    ),
    Estado = 'DISPONIBLE'
FROM age.SlotsCita s
INNER JOIN cat.Sedes se ON se.IdSede = s.IdSede
INNER JOIN cat.Servicios sv ON sv.IdServicio = s.IdServicio
WHERE se.Codigo = 'G1-SEDE'
  AND sv.Codigo = 'G1-CONS'
  AND s.IdMedico IS NULL
  AND s.InicioSlot = '2030-01-15T08:00:00';
GO

;WITH N AS (
    SELECT TOP (1000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS Numero
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
)
INSERT INTO pac.Pacientes
(
    CodigoPaciente, DPIoDocumento, Nombres, Apellidos,
    FechaNacimiento, Sexo, Telefono, Correo, Direccion
)
SELECT
    CONCAT('G1-PAC-', RIGHT(CONCAT('0000', Numero), 4)),
    CONCAT('G1-DPI-', RIGHT(CONCAT('0000', Numero), 4)),
    CONCAT('Paciente G1 ', Numero),
    'Prueba Concurrencia',
    DATEFROMPARTS(1990, 1, 1),
    CASE WHEN Numero % 2 = 0 THEN 'F' ELSE 'M' END,
    '0000-0000',
    CONCAT('g1.paciente.', Numero, '@clinica.local'),
    'Datos de prueba Semana 3'
FROM N
WHERE NOT EXISTS (
    SELECT 1
    FROM pac.Pacientes p
    WHERE p.CodigoPaciente = CONCAT('G1-PAC-', RIGHT(CONCAT('0000', Numero), 4))
);
GO

SELECT
    'G1 listo' AS Estado,
    s.IdSlot AS ID_SLOT,
    se.IdSede AS ID_SEDE,
    sv.IdServicio AS ID_SERVICIO,
    e.IdEspecialidad AS ID_ESPECIALIDAD,
    s.Capacidad AS CAPACIDAD_SLOT,
    MIN(p.IdPaciente) AS ID_PACIENTE_BASE,
    COUNT(p.IdPaciente) AS PACIENTES_G1
FROM age.SlotsCita s
INNER JOIN cat.Sedes se ON se.IdSede = s.IdSede
INNER JOIN cat.Servicios sv ON sv.IdServicio = s.IdServicio
INNER JOIN cat.Especialidades e ON e.IdEspecialidad = sv.IdEspecialidad
CROSS JOIN pac.Pacientes p
WHERE se.Codigo = 'G1-SEDE'
  AND sv.Codigo = 'G1-CONS'
  AND e.Codigo = 'G1-GEN'
  AND s.IdMedico IS NULL
  AND s.InicioSlot = '2030-01-15T08:00:00'
  AND p.CodigoPaciente LIKE 'G1-PAC-%'
GROUP BY
    s.IdSlot,
    se.IdSede,
    sv.IdServicio,
    e.IdEspecialidad,
    s.Capacidad;
GO
