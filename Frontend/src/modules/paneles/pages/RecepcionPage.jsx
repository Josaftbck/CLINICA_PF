import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';

import { useRealtimeChannel } from '../hooks/useRealtimeChannel.js';
import { obtenerPanelRecepcion } from '../services/panelesService.js';
import { connectionLabel, eventLabel } from '../utils/displayLabels.js';

export function RecepcionPage() {
  const [searchParams] = useSearchParams();
  const sedeId = Number(searchParams.get('sedeId') || 1);
  const [snapshot, setSnapshot] = useState({ turnos: [], total: 0 });
  const [eventos, setEventos] = useState([]);

  const wsPath = useMemo(() => `/ws/recepcion/${sedeId}`, [sedeId]);

  const handleMessage = useCallback((message) => {
    setEventos((prev) => [message, ...prev].slice(0, 8));
    obtenerPanelRecepcion({ sede_id: sedeId }).then(setSnapshot).catch(() => {});
  }, [sedeId]);

  const { status } = useRealtimeChannel(wsPath, handleMessage);

  useEffect(() => {
    obtenerPanelRecepcion({ sede_id: sedeId }).then(setSnapshot).catch(() => {});
  }, [sedeId]);

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Recepción</p>
          <h2>Sala de espera</h2>
          <p>Consulta qué pacientes están esperando y ve los cambios al momento.</p>
        </div>
        <Link className="btn btn-primary rounded-pill fw-bold" to="/sala-espera">
          <i className="bi bi-ticket-perforated me-2" />
          Gestionar sala
        </Link>
      </div>

      <div className="row g-4">
        <div className="col-12 col-xl-8">
          <div className="soft-card">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">Pacientes esperando</h3>
                <p>{snapshot.total || snapshot.turnos?.length || 0} paciente(s) en operación.</p>
              </div>
              <span className="live-pill">{connectionLabel(status)}</span>
            </div>

            <div className="appointment-list">
              {snapshot.turnos?.length ? snapshot.turnos.map((turno) => (
                <article className="appointment-card" key={turno.IdTurno}>
                  <div className="appointment-main">
                    <div className="appointment-icon"><i className="bi bi-person-vcard" /></div>
                    <div>
                      <div className="appointment-title-row">
                        <h3>{turno.NumeroTurno}</h3>
                        <span className="appointment-status appointment-confirmed">{turno.Estado}</span>
                      </div>
                      <p className="appointment-code">{turno.Paciente}</p>
                      <div className="appointment-meta">
                        <span><i className="bi bi-flag" />{turno.Prioridad}</span>
                        <span><i className="bi bi-clipboard2-pulse" />{turno.Servicio}</span>
                        <span><i className="bi bi-door-open" />{turno.Estacion || 'Sin estación'}</span>
                      </div>
                    </div>
                  </div>
                </article>
              )) : (
                <div className="empty-state">
                  <i className="bi bi-inboxes" />
                  <h3>Sin pacientes en espera</h3>
                  <p>Los pacientes aparecerán aquí cuando recepción genere o llame un turno.</p>
                </div>
              )}
            </div>
          </div>
        </div>

        <div className="col-12 col-xl-4">
          <div className="soft-card">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">Actividad reciente</h3>
                <p>Cambios realizados en recepción y consultorios.</p>
              </div>
            </div>
            <div className="event-feed">
              {eventos.length ? eventos.map((evento, index) => (
                <article key={`${evento.type}-${index}`}>
                  <strong>{eventLabel(evento.type)}</strong>
                  <small>{new Date().toLocaleTimeString()}</small>
                </article>
              )) : <p>Esperando actividad...</p>}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
