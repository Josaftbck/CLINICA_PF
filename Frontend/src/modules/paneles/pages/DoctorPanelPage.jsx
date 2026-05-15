import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';

import { useRealtimeChannel } from '../hooks/useRealtimeChannel.js';
import { obtenerPanelDoctor } from '../services/panelesService.js';
import { connectionLabel, eventLabel } from '../utils/displayLabels.js';

export function DoctorPanelPage() {
  const [searchParams] = useSearchParams();
  const medicoId = Number(searchParams.get('medicoId') || 1);
  const [snapshot, setSnapshot] = useState({ turnos: [] });
  const [lastEvent, setLastEvent] = useState(null);

  const wsPath = useMemo(() => `/ws/doctor/${medicoId}`, [medicoId]);
  const refresh = useCallback(() => {
    obtenerPanelDoctor({ medico_id: medicoId }).then(setSnapshot).catch(() => {});
  }, [medicoId]);

  const { status } = useRealtimeChannel(wsPath, useCallback((message) => {
    setLastEvent(message);
    refresh();
  }, [refresh]));

  useEffect(() => refresh(), [refresh]);

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Atención médica</p>
          <h2>Pacientes para atender</h2>
          <p>Revisa los pacientes llamados y continúa con la consulta clínica.</p>
        </div>
        <span className="live-pill">{connectionLabel(status)}</span>
      </div>

      <div className="row g-4">
        <div className="col-12 col-xl-8">
          <div className="soft-card">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">Lista de atención</h3>
                <p>Pacientes llamados para consulta.</p>
              </div>
              <Link className="btn btn-primary rounded-pill fw-bold" to="/clinica">
                <i className="bi bi-clipboard2-pulse me-2" />
                Ir a clínica
              </Link>
            </div>
            <div className="appointment-list">
              {snapshot.turnos?.length ? snapshot.turnos.map((turno) => (
                <article className="appointment-card" key={turno.IdTurno}>
                  <div className="appointment-main">
                    <div className="appointment-icon"><i className="bi bi-heart-pulse" /></div>
                    <div>
                      <div className="appointment-title-row">
                        <h3>{turno.NumeroTurno}</h3>
                        <span className="appointment-status appointment-confirmed">{turno.Estado}</span>
                      </div>
                      <p className="appointment-code">{turno.Paciente}</p>
                      <div className="appointment-meta">
                        <span><i className="bi bi-file-medical" />Consulta {turno.IdConsulta || 'pendiente'}</span>
                        <span><i className="bi bi-clock" />{turno.LlamadoEn ? new Date(turno.LlamadoEn).toLocaleTimeString() : 'Sin llamada'}</span>
                      </div>
                    </div>
                  </div>
                </article>
              )) : (
                <div className="empty-state">
                  <i className="bi bi-person-check" />
                  <h3>Sin pacientes llamados</h3>
                  <p>Cuando recepción llame un paciente aparecerá aquí.</p>
                </div>
              )}
            </div>
          </div>
        </div>

        <div className="col-12 col-xl-4">
          <div className="soft-card">
            <h3 className="card-title mb-3">Actividad reciente</h3>
            {lastEvent ? (
              <div className="friendly-event">
                <i className="bi bi-bell" />
                <div>
                  <strong>{eventLabel(lastEvent.type)}</strong>
                  <p>La información de la lista se actualizó automáticamente.</p>
                </div>
              </div>
            ) : (
              <p className="text-muted mb-0">Sin cambios recientes.</p>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
