import { useCallback, useMemo, useState } from 'react';
import { useParams } from 'react-router-dom';

import { useRealtimeChannel } from '../hooks/useRealtimeChannel.js';
import { connectionLabel, eventLabel } from '../utils/displayLabels.js';

export function EstacionPage() {
  const { estacionId = '1' } = useParams();
  const [eventos, setEventos] = useState([]);
  const [turnoActual, setTurnoActual] = useState(null);
  const wsPath = useMemo(() => `/ws/estacion/${estacionId}`, [estacionId]);

  const { status } = useRealtimeChannel(wsPath, useCallback((message) => {
    setEventos((prev) => [message, ...prev].slice(0, 10));
    if (message.type === 'turno_llamado') {
      setTurnoActual(message.data);
    }
  }, []));

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Estación #{estacionId}</p>
          <h2>Pantalla de atención</h2>
          <p>Consulta el turno actual de esta estación.</p>
        </div>
        <span className="live-pill">{connectionLabel(status)}</span>
      </div>

      <div className="station-focus soft-card">
        <span>Turno en estación</span>
        <strong>{turnoActual?.numeroTurno || '--'}</strong>
        <p>{turnoActual?.paciente || 'Esperando llamada de turno'}</p>
      </div>

      <div className="soft-card mt-4">
        <h3 className="card-title mb-3">Actividad</h3>
        <div className="event-feed">
          {eventos.length ? eventos.map((evento, index) => (
            <article key={`${evento.type}-${index}`}>
              <strong>{eventLabel(evento.type)}</strong>
              <small>{new Date().toLocaleTimeString()}</small>
            </article>
          )) : <p>Sin actividad todavía.</p>}
        </div>
      </div>
    </div>
  );
}
