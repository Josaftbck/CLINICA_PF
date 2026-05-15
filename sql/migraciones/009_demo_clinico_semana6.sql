USE ClinicaIntegralOLTP;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_PADDING ON;
GO
SET ANSI_WARNINGS ON;
GO
SET ARITHABORT ON;
GO
SET CONCAT_NULL_YIELDS_NULL ON;
GO
SET NUMERIC_ROUNDABORT OFF;
GO

DECLARE
    @HashAdmin NVARCHAR(255),
    @IdRolAdmin INT,
    @IdRolMedico INT,
    @IdRolTecnico INT,
    @IdUsuarioAdmin BIGINT,
    @IdUsuarioMedico BIGINT,
    @IdUsuarioTecnico BIGINT,
    @IdSede INT,
    @IdEspecialidad INT,
    @IdServicio INT,
    @IdMedico BIGINT,
    @IdPacienteConsulta BIGINT,
    @IdPacienteAlergia BIGINT,
    @IdSlot BIGINT,
    @IdCita BIGINT,
    @IdPrioridadNormal INT,
    @IdTurno BIGINT,
    @IdConsultaCerrada BIGINT,
    @IdDxGastritis INT,
    @IdDxCefalea INT,
    @IdParacetamol INT,
    @IdIbuprofeno INT,
    @IdAmoxicilina INT,
    @IdMedParacetamol INT,
    @IdMedIbuprofeno INT,
    @IdMedAmoxicilina INT,
    @IdTipoLab INT,
    @IdTipoImg INT;

SELECT @HashAdmin = HashPassword FROM seg.Usuarios WHERE Usuario = 'admin';
SET @HashAdmin = ISNULL(@HashAdmin, '$pbkdf2-sha256$29000$shZCiBECgPDe.39PqbUWgg$GZIh4pEPGt8ijRb7RnxKFmtKKk49xwZaPOercgfOUq8');

SELECT @IdRolAdmin = IdRol FROM seg.Roles WHERE Codigo = 'ADMIN';
SELECT @IdRolMedico = IdRol FROM seg.Roles WHERE Codigo = 'MEDICO';
SELECT @IdRolTecnico = IdRol FROM seg.Roles WHERE Codigo = 'TECNICO';
SELECT @IdPrioridadNormal = IdPrioridad FROM cat.PrioridadesTurno WHERE Codigo = 'NORMAL';

IF NOT EXISTS (SELECT 1 FROM seg.Usuarios WHERE Usuario = 'dra.morales')
BEGIN
    INSERT INTO seg.Usuarios (IdRol, Usuario, HashPassword, NombreCompleto, Correo, Telefono)
    VALUES (@IdRolMedico, 'dra.morales', @HashAdmin, 'Dra. Laura Morales', 'laura.morales@clinica.local', '5555-1101');
END;

IF NOT EXISTS (SELECT 1 FROM seg.Usuarios WHERE Usuario = 'tec.rivera')
BEGIN
    INSERT INTO seg.Usuarios (IdRol, Usuario, HashPassword, NombreCompleto, Correo, Telefono)
    VALUES (@IdRolTecnico, 'tec.rivera', @HashAdmin, 'Técnico Carlos Rivera', 'carlos.rivera@clinica.local', '5555-2202');
END;

SELECT @IdUsuarioAdmin = IdUsuario FROM seg.Usuarios WHERE Usuario = 'admin';
SELECT @IdUsuarioMedico = IdUsuario FROM seg.Usuarios WHERE Usuario = 'dra.morales';
SELECT @IdUsuarioTecnico = IdUsuario FROM seg.Usuarios WHERE Usuario = 'tec.rivera';

IF NOT EXISTS (SELECT 1 FROM cat.Sedes WHERE Codigo = 'DEMO-CENTRAL')
BEGIN
    INSERT INTO cat.Sedes (Codigo, Nombre, Direccion, Telefono)
    VALUES ('DEMO-CENTRAL', 'Clínica Central Zona 10', 'Zona 10, Ciudad de Guatemala', '2300-1000');
END;

IF NOT EXISTS (SELECT 1 FROM cat.Especialidades WHERE Codigo = 'DEMO-MG')
BEGIN
    INSERT INTO cat.Especialidades (Codigo, Nombre)
    VALUES ('DEMO-MG', 'Medicina general');
END;

SELECT @IdSede = IdSede FROM cat.Sedes WHERE Codigo = 'DEMO-CENTRAL';
SELECT @IdEspecialidad = IdEspecialidad FROM cat.Especialidades WHERE Codigo = 'DEMO-MG';

IF NOT EXISTS (SELECT 1 FROM cat.Servicios WHERE Codigo = 'DEMO-CONS-MG')
BEGIN
    INSERT INTO cat.Servicios (IdEspecialidad, Codigo, Nombre, MinutosSlot, CapacidadDefault, RequiereConfirmacion)
    VALUES (@IdEspecialidad, 'DEMO-CONS-MG', 'Consulta medicina general', 15, 20, 1);
END;

SELECT @IdServicio = IdServicio FROM cat.Servicios WHERE Codigo = 'DEMO-CONS-MG';

IF NOT EXISTS (SELECT 1 FROM cat.Medicos WHERE NumeroColegiado = 'COL-DEMO-1001')
BEGIN
    INSERT INTO cat.Medicos (IdUsuario, IdEspecialidad, NumeroColegiado)
    VALUES (@IdUsuarioMedico, @IdEspecialidad, 'COL-DEMO-1001');
END;

SELECT @IdMedico = IdMedico FROM cat.Medicos WHERE NumeroColegiado = 'COL-DEMO-1001';

IF NOT EXISTS (SELECT 1 FROM pac.Pacientes WHERE CodigoPaciente = 'DEMO-PAC-001')
BEGIN
    INSERT INTO pac.Pacientes
    (
        CodigoPaciente, DPIoDocumento, Nombres, Apellidos,
        FechaNacimiento, Sexo, Telefono, Correo, Direccion
    )
    VALUES
    (
        'DEMO-PAC-001', '3000000000101', 'María Fernanda', 'López García',
        '1992-04-18', 'F', '5555-3101', 'maria.lopez@example.com', 'Zona 11, Ciudad de Guatemala'
    );
END;

IF NOT EXISTS (SELECT 1 FROM pac.Pacientes WHERE CodigoPaciente = 'DEMO-PAC-002')
BEGIN
    INSERT INTO pac.Pacientes
    (
        CodigoPaciente, DPIoDocumento, Nombres, Apellidos,
        FechaNacimiento, Sexo, Telefono, Correo, Direccion
    )
    VALUES
    (
        'DEMO-PAC-002', '3000000000202', 'José Alejandro', 'Pérez Castillo',
        '1986-09-03', 'M', '5555-3102', 'jose.perez@example.com', 'Mixco, Guatemala'
    );
END;

SELECT @IdPacienteConsulta = IdPaciente FROM pac.Pacientes WHERE CodigoPaciente = 'DEMO-PAC-001';
SELECT @IdPacienteAlergia = IdPaciente FROM pac.Pacientes WHERE CodigoPaciente = 'DEMO-PAC-002';

IF NOT EXISTS (SELECT 1 FROM cat.PrincipiosActivos WHERE Codigo = 'PARACETAMOL')
    INSERT INTO cat.PrincipiosActivos (Codigo, Nombre) VALUES ('PARACETAMOL', 'Paracetamol');

IF NOT EXISTS (SELECT 1 FROM cat.PrincipiosActivos WHERE Codigo = 'IBUPROFENO')
    INSERT INTO cat.PrincipiosActivos (Codigo, Nombre) VALUES ('IBUPROFENO', 'Ibuprofeno');

IF NOT EXISTS (SELECT 1 FROM cat.PrincipiosActivos WHERE Codigo = 'AMOXICILINA')
    INSERT INTO cat.PrincipiosActivos (Codigo, Nombre) VALUES ('AMOXICILINA', 'Amoxicilina');

SELECT @IdParacetamol = IdPrincipioActivo FROM cat.PrincipiosActivos WHERE Codigo = 'PARACETAMOL';
SELECT @IdIbuprofeno = IdPrincipioActivo FROM cat.PrincipiosActivos WHERE Codigo = 'IBUPROFENO';
SELECT @IdAmoxicilina = IdPrincipioActivo FROM cat.PrincipiosActivos WHERE Codigo = 'AMOXICILINA';

IF NOT EXISTS (SELECT 1 FROM cat.Medicamentos WHERE Codigo = 'ACET-500')
    INSERT INTO cat.Medicamentos (IdPrincipioActivo, Codigo, Nombre, Presentacion)
    VALUES (@IdParacetamol, 'ACET-500', 'Acetaminofén 500 mg', 'Tableta');

IF NOT EXISTS (SELECT 1 FROM cat.Medicamentos WHERE Codigo = 'IBU-400')
    INSERT INTO cat.Medicamentos (IdPrincipioActivo, Codigo, Nombre, Presentacion)
    VALUES (@IdIbuprofeno, 'IBU-400', 'Ibuprofeno 400 mg', 'Tableta');

IF NOT EXISTS (SELECT 1 FROM cat.Medicamentos WHERE Codigo = 'AMOX-500')
    INSERT INTO cat.Medicamentos (IdPrincipioActivo, Codigo, Nombre, Presentacion)
    VALUES (@IdAmoxicilina, 'AMOX-500', 'Amoxicilina 500 mg', 'Cápsula');

SELECT @IdMedParacetamol = IdMedicamento FROM cat.Medicamentos WHERE Codigo = 'ACET-500';
SELECT @IdMedIbuprofeno = IdMedicamento FROM cat.Medicamentos WHERE Codigo = 'IBU-400';
SELECT @IdMedAmoxicilina = IdMedicamento FROM cat.Medicamentos WHERE Codigo = 'AMOX-500';

IF NOT EXISTS (SELECT 1 FROM pac.AlergiasPaciente WHERE IdPaciente = @IdPacienteAlergia AND IdPrincipioActivo = @IdAmoxicilina)
BEGIN
    INSERT INTO pac.AlergiasPaciente (IdPaciente, IdPrincipioActivo, Severidad, Notas, RegistradoPor)
    VALUES (@IdPacienteAlergia, @IdAmoxicilina, 'ALTA', 'Urticaria y dificultad respiratoria reportada por paciente', @IdUsuarioAdmin);
END;

IF NOT EXISTS (SELECT 1 FROM cat.Diagnosticos WHERE Codigo = 'K29.7')
    INSERT INTO cat.Diagnosticos (Codigo, Nombre) VALUES ('K29.7', 'Gastritis no especificada');

IF NOT EXISTS (SELECT 1 FROM cat.Diagnosticos WHERE Codigo = 'R51')
    INSERT INTO cat.Diagnosticos (Codigo, Nombre) VALUES ('R51', 'Cefalea');

SELECT @IdDxGastritis = IdDiagnostico FROM cat.Diagnosticos WHERE Codigo = 'K29.7';
SELECT @IdDxCefalea = IdDiagnostico FROM cat.Diagnosticos WHERE Codigo = 'R51';

IF NOT EXISTS (SELECT 1 FROM cat.TiposOrden WHERE Codigo = 'LAB')
    INSERT INTO cat.TiposOrden (Codigo, Nombre) VALUES ('LAB', 'Laboratorio');

IF NOT EXISTS (SELECT 1 FROM cat.TiposOrden WHERE Codigo = 'IMG')
    INSERT INTO cat.TiposOrden (Codigo, Nombre) VALUES ('IMG', 'Imagen');

IF NOT EXISTS (SELECT 1 FROM cat.TiposOrden WHERE Codigo = 'RX')
    INSERT INTO cat.TiposOrden (Codigo, Nombre) VALUES ('RX', 'Rayos X');

SELECT @IdTipoLab = IdTipoOrden FROM cat.TiposOrden WHERE Codigo = 'LAB';
SELECT @IdTipoImg = IdTipoOrden FROM cat.TiposOrden WHERE Codigo = 'IMG';

IF NOT EXISTS (
    SELECT 1 FROM age.SlotsCita
    WHERE IdSede = @IdSede
      AND IdServicio = @IdServicio
      AND IdMedico = @IdMedico
      AND InicioSlot = '2030-02-01T09:00:00'
)
BEGIN
    INSERT INTO age.SlotsCita
    (
        IdSede, IdServicio, IdMedico, IdEstacion,
        InicioSlot, FinSlot, Capacidad, ConteoReservado, ConteoConfirmado, Estado
    )
    VALUES
    (
        @IdSede, @IdServicio, @IdMedico, NULL,
        '2030-02-01T09:00:00', '2030-02-01T09:15:00', 20, 0, 1, 'DISPONIBLE'
    );
END;

SELECT @IdSlot = IdSlot
FROM age.SlotsCita
WHERE IdSede = @IdSede
  AND IdServicio = @IdServicio
  AND IdMedico = @IdMedico
  AND InicioSlot = '2030-02-01T09:00:00';

IF NOT EXISTS (SELECT 1 FROM age.Citas WHERE CodigoCita = 'DEMO-CITA-CLINICA-001')
BEGIN
    INSERT INTO age.Citas
    (
        CodigoCita, IdPaciente, IdSede, IdServicio, IdEspecialidad,
        IdMedico, IdSlot, Estado, ConfirmadaEn, Canal
    )
    VALUES
    (
        'DEMO-CITA-CLINICA-001', @IdPacienteConsulta, @IdSede, @IdServicio,
        @IdEspecialidad, @IdMedico, @IdSlot, 'CONFIRMADA', SYSDATETIME(), 'DEMO'
    );
END;

SELECT @IdCita = IdCita FROM age.Citas WHERE CodigoCita = 'DEMO-CITA-CLINICA-001';

IF NOT EXISTS (
    SELECT 1
    FROM tur.Turnos
    WHERE NumeroTurno = 'DEMO-CLIN-001'
)
BEGIN
    INSERT INTO tur.Turnos
    (
        NumeroTurno, IdCita, IdPaciente, IdSede, IdServicio,
        IdEstacion, IdPrioridad, Estado, LlamadoEn, LlamadoPor
    )
    VALUES
    (
        'DEMO-CLIN-001', @IdCita, @IdPacienteConsulta, @IdSede, @IdServicio,
        NULL, @IdPrioridadNormal, 'LLAMADO', SYSDATETIME(), @IdUsuarioAdmin
    );
END;

SELECT @IdTurno = IdTurno FROM tur.Turnos WHERE NumeroTurno = 'DEMO-CLIN-001';

IF NOT EXISTS (SELECT 1 FROM cli.ConsultasClinicas WHERE IdTurno = @IdTurno)
BEGIN
    INSERT INTO cli.ConsultasClinicas
    (
        IdTurno, IdCita, IdPaciente, IdMedico, Estado,
        MotivoConsulta, HallazgosClinicos, Evaluacion, PlanTratamiento
    )
    VALUES
    (
        @IdTurno, @IdCita, @IdPacienteConsulta, @IdMedico, 'ABIERTA',
        'Dolor epigástrico de 3 días de evolución',
        'Dolor a la palpación en epigastrio, sin signos de alarma',
        'Cuadro compatible con gastritis',
        'Tratamiento sintomático y control en 7 días'
    );

    SET @IdConsultaCerrada = SCOPE_IDENTITY();

    INSERT INTO cli.SignosVitales
    (
        IdConsulta, Temperatura, FrecuenciaCardiaca, FrecuenciaRespiratoria,
        PresionSistolica, PresionDiastolica, SaturacionOxigeno, PesoKg, TallaM
    )
    VALUES
    (
        @IdConsultaCerrada, 36.8, 78, 16, 118, 76, 98, 68.50, 1.64
    );

    INSERT INTO cli.DiagnosticosConsulta (IdConsulta, IdDiagnostico, TipoDiagnostico, Notas)
    VALUES (@IdConsultaCerrada, @IdDxGastritis, 'PRINCIPAL', 'Diagnóstico demo Semana 6');

    UPDATE cli.ConsultasClinicas
    SET Estado = 'CERRADA',
        CerradaEn = SYSDATETIME(),
        FirmaUsuarioId = @IdUsuarioMedico,
        FirmaRolId = @IdRolMedico,
        EstaBloqueada = 1
    WHERE IdConsulta = @IdConsultaCerrada;
END
ELSE
BEGIN
    SELECT @IdConsultaCerrada = IdConsulta FROM cli.ConsultasClinicas WHERE IdTurno = @IdTurno;
END;

SELECT
    'Demo clinico Semana 6 listo' AS Estado,
    @IdUsuarioMedico AS ID_USUARIO_MEDICO,
    @IdMedico AS ID_MEDICO,
    @IdPacienteConsulta AS ID_PACIENTE_CONSULTA,
    @IdPacienteAlergia AS ID_PACIENTE_ALERGIA_AMOXICILINA,
    @IdTurno AS ID_TURNO_LLAMADO,
    @IdConsultaCerrada AS ID_CONSULTA_CERRADA,
    @IdDxGastritis AS ID_DX_GASTRITIS,
    @IdMedParacetamol AS ID_MED_PARACETAMOL,
    @IdMedIbuprofeno AS ID_MED_IBUPROFENO,
    @IdMedAmoxicilina AS ID_MED_AMOXICILINA,
    @IdTipoLab AS ID_TIPO_ORDEN_LAB,
    @IdTipoImg AS ID_TIPO_ORDEN_IMG;
GO
