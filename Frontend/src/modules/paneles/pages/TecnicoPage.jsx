import { useCallback, useEffect, useMemo, useState } from 'react';

import { useRealtimeChannel } from '../hooks/useRealtimeChannel.js';
import { actualizarOrden, listarOrdenes } from '../services/ordenesPanelService.js';
import { connectionLabel, eventLabel } from '../utils/displayLabels.js';

const estadoLabel = {
  SOLICITADA: 'Pendiente',
  EN_PROCESO: 'En proceso',
  COMPLETADA: 'Completada',
  ENTREGADA: 'Entregada',
};

export function TecnicoPage() {
  const [ordenes, setOrdenes] = useState([]);
  const [filtro, setFiltro] = useState('SOLICITADA');
  const [mensaje, setMensaje] = useState(null);
  const [loading, setLoading] = useState(false);
  const [lastEvent, setLastEvent] = useState(null);

  const refresh = useCallback(async () => {
    setLoading(true);
    try {
      const data = await listarOrdenes(filtro ? { estado: filtro } : {});
      setOrdenes(data);
    } catch {
      setMensaje({ type: 'danger', text: 'No se pudieron cargar las órdenes médicas.' });
    } finally {
      setLoading(false);
    }
  }, [filtro]);

  const { status } = useRealtimeChannel('/ws/tecnico/1', useCallback((message) => {
    setLastEvent(message);
    refresh();
  }, [refresh]));

  useEffect(() => {
    refresh();
  }, [refresh]);

  const resumen = useMemo(() => ({
    pendientes: ordenes.filter((orden) => orden.estado === 'SOLICITADA').length,
    proceso: ordenes.filter((orden) => orden.estado === 'EN_PROCESO').length,
    completadas: ordenes.filter((orden) => orden.estado === 'COMPLETADA').length,
  }), [ordenes]);

  async function cambiarEstado(orden, nuevoEstado) {
    setLoading(true);
    setMensaje(null);
    try {
      await actualizarOrden(orden.id_orden, {
        nuevo_estado: nuevoEstado,
        notas: `Orden marcada como ${estadoLabel[nuevoEstado] || nuevoEstado}`,
      });
      setMensaje({ type: 'success', text: 'Orden actualizada correctamente.' });
      await refresh();
    } catch {
      setMensaje({ type: 'danger', text: 'No se pudo actualizar la orden.' });
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Apoyo clínico</p>
          <h2>Órdenes médicas</h2>
          <p>Consulta estudios solicitados y actualiza su avance para el médico.</p>
        </div>
        <span className="live-pill">{connectionLabel(status)}</span>
      </div>

      <div className="row g-3 mb-4">
        <div className="col-12 col-md-4">
          <div className="stat-card"><i className="bi bi-hourglass-split" /><span>Pendientes</span><strong>{resumen.pendientes}</strong></div>
        </div>
        <div className="col-12 col-md-4">
          <div className="stat-card"><i className="bi bi-activity" /><span>En proceso</span><strong>{resumen.proceso}</strong></div>
        </div>
        <div className="col-12 col-md-4">
          <div className="stat-card"><i className="bi bi-check2-circle" /><span>Completadas</span><strong>{resumen.completadas}</strong></div>
        </div>
      </div>

      {mensaje ? (
        <div className={`alert alert-${mensaje.type} rounded-4`}>
          <i className={`bi ${mensaje.type === 'success' ? 'bi-check-circle' : 'bi-exclamation-triangle'} me-2`} />
          {mensaje.text}
        </div>
      ) : null}

      <div className="soft-card">
        <div className="section-header">
          <div>
            <h3 className="card-title mb-1">Trabajo pendiente</h3>
            <p>{lastEvent ? eventLabel(lastEvent.type) : 'Las nuevas órdenes aparecerán automáticamente.'}</p>
          </div>
          <div className="d-flex gap-2">
            <select className="form-select rounded-pill" value={filtro} onChange={(event) => setFiltro(event.target.value)}>
              <option value="">Todas</option>
              <option value="SOLICITADA">Pendientes</option>
              <option value="EN_PROCESO">En proceso</option>
              <option value="COMPLETADA">Completadas</option>
              <option value="ENTREGADA">Entregadas</option>
            </select>
            <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={refresh} disabled={loading}>
              <i className="bi bi-arrow-clockwise me-2" />
              Actualizar
            </button>
          </div>
        </div>

        {ordenes.length ? (
          <div className="appointment-list">
            {ordenes.map((orden) => (
              <article className="appointment-card" key={orden.id_orden}>
                <div className="appointment-main">
                  <div className="appointment-icon"><i className="bi bi-clipboard2-check" /></div>
                  <div>
                    <div className="appointment-title-row">
                      <h3>{orden.tipo_orden}</h3>
                      <span className="appointment-status appointment-confirmed">{estadoLabel[orden.estado] || orden.estado}</span>
                    </div>
                    <p className="appointment-code">{orden.paciente || `Paciente ${orden.id_paciente}`}</p>
                    <div className="appointment-meta">
                      <span><i className="bi bi-person-heart" />{orden.medico || `Médico ${orden.id_medico}`}</span>
                      <span><i className="bi bi-clock" />{new Date(orden.solicitada_en).toLocaleString()}</span>
                    </div>
                  </div>
                </div>
                <div className="appointment-actions">
                  <button className="btn btn-sm btn-light rounded-pill fw-semibold" type="button" onClick={() => cambiarEstado(orden, 'EN_PROCESO')} disabled={loading || orden.estado !== 'SOLICITADA'}>Iniciar estudio</button>
                  <button className="btn btn-sm btn-outline-primary rounded-pill fw-semibold" type="button" onClick={() => cambiarEstado(orden, 'COMPLETADA')} disabled={loading || orden.estado === 'COMPLETADA' || orden.estado === 'ENTREGADA'}>Marcar completado</button>
                  <button className="btn btn-sm btn-primary rounded-pill fw-semibold" type="button" onClick={() => cambiarEstado(orden, 'ENTREGADA')} disabled={loading || orden.estado !== 'COMPLETADA'}>Enviar resultado</button>
                </div>
              </article>
            ))}
          </div>
        ) : (
          <div className="empty-state">
            <i className="bi bi-clipboard2-check" />
            <h3>No hay órdenes pendientes</h3>
            <p>Cuando el médico solicite un estudio aparecerá en esta sección.</p>
          </div>
        )}
      </div>
    </div>
  );
}
