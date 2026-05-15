/*
    Semana 7 - Consultas base para Metabase
    Conectar Metabase a ClinicaIntegralDW y usar estas vistas/consultas.
*/

USE ClinicaIntegralDW;
GO

-- 1. Espera promedio por sede y por hora
SELECT Fecha, Hora, Sede, EsperaPromedioMin
FROM dbo.vw_Metabase_EsperaPromedioSedeHora;

-- 2. SLA% por medico y especialidad
SELECT NombreMedico, Especialidad, Atenciones, SlaPorcentaje
FROM dbo.vw_Metabase_SlaMedicoEspecialidad;

-- 3. No-show por dia/hora y sede
SELECT Fecha, Hora, Sede, NoShows
FROM dbo.vw_Metabase_NoShowDiaHoraSede;

-- 4. Top diagnosticos por mes
SELECT Anio, Mes, Codigo, Diagnostico, Cantidad
FROM dbo.vw_Metabase_TopDiagnosticosMes
ORDER BY Anio DESC, Mes DESC, Cantidad DESC;

-- 5. Top medicamentos por especialidad
SELECT Anio, Mes, Especialidad, Medicamento, Cantidad
FROM dbo.vw_Metabase_TopMedicamentosEspecialidad
ORDER BY Anio DESC, Mes DESC, Especialidad, Cantidad DESC;

-- 6. Demanda: citas solicitadas vs atendidas
SELECT Fecha, Sede, Servicio, CitasSolicitadas, CitasConfirmadas, Atenciones
FROM dbo.vw_Metabase_DemandaCitasVsAtendidas;

-- 7. Productividad: pacientes/hora por medico
SELECT Fecha, Hora, NombreMedico, PacientesAtendidos
FROM dbo.vw_Metabase_ProductividadPacientesHoraMedico;

-- 8. Distribucion de prioridades y cumplimiento de fairness
SELECT Anio, Semana, Sede, Prioridad, Cantidad, Porcentaje
FROM dbo.vw_Metabase_PrioridadesFairness;

-- 9. Backlog de turnos por servicio
SELECT Servicio, Especialidad, Sede, EstadoTurno, Turnos
FROM dbo.vw_Metabase_BacklogTurnosServicio;

-- 10. Tiempos de atencion promedio por servicio
SELECT Servicio, Especialidad, TiempoAtencionPromedioMin, Atenciones
FROM dbo.vw_Metabase_TiemposAtencionServicio;
