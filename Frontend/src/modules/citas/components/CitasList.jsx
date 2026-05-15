const estadoClass = {
  PENDIENTE: 'appointment-pending',
  CONFIRMADA: 'appointment-confirmed',
  CANCELADA: 'appointment-cancelled',
  REPROGRAMADA: 'appointment-rescheduled',
  EXPIRADA: 'appointment-expired',
};

function formatDate(value) {
  if (!value) return 'Horario no disponible';
  return new Date(value).toLocaleString();
}

export function CitasList({ citas, onCancelar, onConfirmar, onDetalle, onReprogramar }) {
  if (!citas.length) {
    return (
      <div className="empty-state">
        <i className="bi bi-calendar2-heart" />
        <h3>No hay citas para mostrar</h3>
        <p>Cuando exista una reserva con los filtros actuales aparecerá en esta sección.</p>
      </div>
    );
  }

  return (
    <div className="appointment-list">
      {citas.map((cita) => (
        <article className="appointment-card" key={cita.id_cita}>
          <div className="appointment-main">
            <div className="appointment-icon">
              <i className="bi bi-calendar2-heart-fill" />
            </div>
            <div>
              <div className="appointment-title-row">
                <h3>{cita.paciente || `Paciente ${cita.id_paciente}`}</h3>
                <span className={`appointment-status ${estadoClass[cita.estado] || 'appointment-default'}`}>
                  {cita.estado}
                </span>
              </div>
              <p className="appointment-code">{cita.codigo_cita}</p>
              <div className="appointment-meta">
                <span>
                  <i className="bi bi-hospital" />
                  {cita.sede || `Sede ${cita.id_sede}`}
                </span>
                <span>
                  <i className="bi bi-clipboard2-pulse" />
                  {cita.servicio || `Servicio ${cita.id_servicio}`}
                </span>
                <span>
                  <i className="bi bi-clock" />
                  {formatDate(cita.inicio_slot)}
                </span>
              </div>
            </div>
          </div>

          <div className="appointment-actions">
            <button className="btn btn-sm btn-light rounded-pill fw-semibold" type="button" onClick={() => onDetalle(cita.id_cita)}>
              <i className="bi bi-eye me-1" />
              Detalle
            </button>
            <button
              className="btn btn-sm btn-outline-primary rounded-pill fw-semibold"
              type="button"
              onClick={() => onConfirmar(cita)}
              disabled={cita.estado !== 'PENDIENTE'}
            >
              <i className="bi bi-check2-circle me-1" />
              Confirmar
            </button>
            <button
              className="btn btn-sm btn-outline-danger rounded-pill fw-semibold"
              type="button"
              onClick={() => onCancelar(cita)}
              disabled={!['PENDIENTE', 'CONFIRMADA'].includes(cita.estado)}
            >
              <i className="bi bi-x-circle me-1" />
              Cancelar
            </button>
            <button
              className="btn btn-sm btn-outline-primary rounded-pill fw-semibold"
              type="button"
              onClick={() => onReprogramar(cita)}
              disabled={!['PENDIENTE', 'CONFIRMADA'].includes(cita.estado)}
            >
              <i className="bi bi-arrow-repeat me-1" />
              Reprogramar
            </button>
          </div>
        </article>
      ))}
    </div>
  );
}
