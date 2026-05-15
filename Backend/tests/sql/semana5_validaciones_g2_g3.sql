USE ClinicaIntegralOLTP;
GO

PRINT 'Validacion G2: una cita confirmada produce maximo un ticket activo';

SELECT
    c.CodigoCita,
    c.Estado AS EstadoCita,
    COUNT(t.IdTurno) AS TicketsActivos
FROM age.Citas c
LEFT JOIN tur.Turnos t
    ON t.IdCita = c.IdCita
   AND t.Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
WHERE c.CodigoCita = 'G2-CITA-0001'
GROUP BY c.CodigoCita, c.Estado;

SELECT COUNT(1) AS CitasConTicketActivoDuplicado
FROM (
    SELECT IdCita
    FROM tur.Turnos
    WHERE IdCita IS NOT NULL
      AND Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
    GROUP BY IdCita
    HAVING COUNT(1) > 1
) d;

PRINT 'Validacion G3: un turno no fue llamado dos veces por concurrencia';

SELECT
    COUNT(1) AS TurnosG3Llamados
FROM tur.Turnos
WHERE NumeroTurno LIKE 'G3-%'
  AND Estado IN ('LLAMADO','EN_ATENCION','FINALIZADO','NO_SHOW','CANCELADO');

SELECT COUNT(1) AS TurnosConDobleLlamado
FROM (
    SELECT h.IdTurno
    FROM tur.HistorialEstadoTurno h
    INNER JOIN tur.Turnos t ON t.IdTurno = h.IdTurno
    WHERE t.NumeroTurno LIKE 'G3-%'
      AND h.EstadoAnterior = 'EN_COLA'
      AND h.EstadoNuevo = 'LLAMADO'
    GROUP BY h.IdTurno
    HAVING COUNT(1) > 1
) d;

SELECT
    t.IdTurno,
    t.NumeroTurno,
    t.Estado,
    t.LlamadoEn,
    COUNT(h.IdHistorial) AS VecesLlamado
FROM tur.Turnos t
LEFT JOIN tur.HistorialEstadoTurno h
    ON h.IdTurno = t.IdTurno
   AND h.EstadoAnterior = 'EN_COLA'
   AND h.EstadoNuevo = 'LLAMADO'
WHERE t.NumeroTurno LIKE 'G3-%'
GROUP BY t.IdTurno, t.NumeroTurno, t.Estado, t.LlamadoEn
HAVING COUNT(h.IdHistorial) > 0
ORDER BY t.LlamadoEn DESC, t.IdTurno DESC;
GO
