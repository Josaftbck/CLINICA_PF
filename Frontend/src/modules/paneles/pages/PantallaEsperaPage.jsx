import { useCallback, useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';

import { useRealtimeChannel } from '../hooks/useRealtimeChannel.js';
import { obtenerPanelPantalla } from '../services/panelesService.js';
import { connectionLabel } from '../utils/displayLabels.js';

function splitTurn(value) {
  if (!value) return { prefix: '', main: '--' };
  const parts = String(value).match(/^([A-Za-z]+-?)(.+)$/);
  if (!parts) return { prefix: '', main: String(value) };
  return { prefix: parts[1], main: parts[2] };
}

function TurnoNumero({ value }) {
  const turn = splitTurn(value);
  return (
    <div className="display-turn-number">
      {turn.prefix ? <span>{turn.prefix}</span> : null}
      <strong>{turn.main}</strong>
    </div>
  );
}

export function PantallaEsperaPage() {
  const [searchParams] = useSearchParams();
  const storedConfig = getStoredConfig();
  const sedeId = Number(searchParams.get('sedeId') || storedConfig.sedeId || 1);
  const servicioId = Number(searchParams.get('servicioId') || storedConfig.servicioId || 1);
  const [pantalla, setPantalla] = useState({ actual: null, proximos: [] });
  const [now, setNow] = useState(new Date());
  const [highlight, setHighlight] = useState(false);

  const wsPath = useMemo(() => `/ws/pantalla/${sedeId}/${servicioId}`, [sedeId, servicioId]);

  const handleMessage = useCallback((message) => {
    if (message.type === 'cola_actualizada') {
      setPantalla(message.data);
    }
    if (message.type === 'turno_llamado') {
      setHighlight(true);
      window.setTimeout(() => setHighlight(false), 2200);
    }
  }, []);

  const { status } = useRealtimeChannel(wsPath, handleMessage);

  useEffect(() => {
    obtenerPanelPantalla({ sede_id: sedeId, servicio_id: servicioId }).then(setPantalla).catch(() => {});
  }, [sedeId, servicioId]);

  useEffect(() => {
    const timer = window.setInterval(() => {
      obtenerPanelPantalla({ sede_id: sedeId, servicio_id: servicioId }).then(setPantalla).catch(() => {});
    }, 5000);
    return () => window.clearInterval(timer);
  }, [sedeId, servicioId]);

  useEffect(() => {
    const timer = window.setInterval(() => setNow(new Date()), 1000);
    return () => window.clearInterval(timer);
  }, []);

  return (
    <main className={`waiting-screen ${highlight ? 'is-calling' : ''}`}>
      <header className="waiting-header">
        <div>
          <span>Clínica SUR</span>
          <h1>Sala de espera</h1>
        </div>
        <div className="waiting-clock">
          <strong>{now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}</strong>
          <small>{connectionLabel(status)} · Sede {sedeId} / Servicio {servicioId}</small>
        </div>
      </header>

      <div className="waiting-layout">
        <section className="waiting-current">
          <span>Turno llamado</span>
          <TurnoNumero value={pantalla.actual?.numero_turno} />
          <p>{pantalla.actual?.estacion || 'Diríjase al área indicada por recepción'}</p>
        </section>

        <section className="waiting-next">
          <h2>Próximos turnos</h2>
          <div className="waiting-next-list">
            {pantalla.proximos?.length ? pantalla.proximos.slice(0, 6).map((turno) => {
              const item = splitTurn(turno.numero_turno);
              return (
                <article key={turno.id_turno}>
                  <strong>{item.prefix}<b>{item.main}</b></strong>
                  <span>{turno.prioridad}</span>
                </article>
              );
            }) : (
              <p>Sin turnos pendientes</p>
            )}
          </div>
        </section>
      </div>
    </main>
  );
}

function getStoredConfig() {
  try {
    return JSON.parse(window.localStorage.getItem('clinicaPantallaEspera') || '{}');
  } catch {
    return {};
  }
}
