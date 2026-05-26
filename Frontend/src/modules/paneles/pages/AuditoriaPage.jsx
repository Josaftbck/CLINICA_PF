import { useEffect, useState } from 'react';

import { listarAuditoria } from '../../clinica/services/clinicaService.js';

export function AuditoriaPage() {
  const [actividad, setActividad] = useState([]);
  const [loading, setLoading] = useState(false);
  const [mensaje, setMensaje] = useState('');

  async function cargarActividad() {
    setLoading(true);
    setMensaje('');
    try {
      const data = await listarAuditoria();
      setActividad(data);
    } catch {
      setMensaje('No se pudo cargar la actividad reciente.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    cargarActividad();
  }, []);

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Control</p>
          <h2>Auditoría</h2>
          <p>Revisa cambios importantes y trazabilidad de la operación clínica.</p>
        </div>
        <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={cargarActividad} disabled={loading}>
          <i className="bi bi-arrow-clockwise me-2" />
          Actualizar
        </button>
      </div>

      {mensaje ? <div className="alert alert-danger rounded-4">{mensaje}</div> : null}

      <div className="soft-card">
        <div className="section-header">
          <div>
            <h3 className="card-title mb-1">Actividad reciente</h3>
            <p>{loading ? 'Cargando información...' : `${actividad.length} registro(s) encontrados`}</p>
          </div>
        </div>

        {actividad.length ? (
          <div className="appointment-list">
            {actividad.slice(0, 40).map((item) => (
              <article className="appointment-card" key={item.id_auditoria}>
                <div className="appointment-main">
                  <div className="appointment-icon"><i className="bi bi-shield-check" /></div>
                  <div>
                    <div className="appointment-title-row">
                      <h3>{item.accion}</h3>
                      <span className="appointment-status appointment-default">{new Date(item.fecha_accion).toLocaleString()}</span>
                    </div>
                    <p className="appointment-code">{item.nombre_entidad} #{item.id_entidad}</p>
                    <p>{item.motivo || 'Cambio registrado sin comentario adicional.'}</p>
                  </div>
                </div>
              </article>
            ))}
          </div>
        ) : (
          <div className="empty-state">
            <i className="bi bi-shield-check" />
            <h3>No hay actividad para mostrar</h3>
            <p>Los cambios importantes aparecerán aquí cuando se registren.</p>
          </div>
        )}
      </div>
    </div>
  );
}
