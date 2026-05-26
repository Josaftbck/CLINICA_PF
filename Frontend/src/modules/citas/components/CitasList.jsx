import { Link } from 'react-router-dom';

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

function formatStatus(status) {
  const labels = {
    PENDIENTE: 'Pendiente de confirmar',
    CONFIRMADA: 'Confirmada',
    CANCELADA: 'Cancelada',
    REPROGRAMADA: 'Reprogramada',
    EXPIRADA: 'Expirada',
  };
  return labels[status] || status;
}

function nextStep(cita) {
  if (cita.estado === 'PENDIENTE') {
    return 'Confirmar la cita con el paciente antes del día de atención.';
  }
  if (cita.estado === 'CONFIRMADA') {
    return 'Cuando el paciente se presente, registra su llegada en Ingreso.';
  }
  if (cita.estado === 'REPROGRAMADA') {
    return 'Esta cita fue movida a otro horario. Revisa la nueva cita relacionada.';
  }
  if (cita.estado === 'CANCELADA') {
    return 'No requiere atención. Conserva el registro para historial.';
  }
  if (cita.estado === 'EXPIRADA') {
    return 'La cita venció sin confirmación o atención.';
  }
  return 'Revisa el detalle para continuar.';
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
          <div className="appointment-card-header">
            <div className="appointment-patient">
              <span className="appointment-icon">
                <i className="bi bi-person-vcard" />
              </span>
              <div>
                <h3>{cita.paciente || `Paciente ${cita.id_paciente}`}</h3>
                <small>{cita.codigo_cita}</small>
              </div>
            </div>
            <span className={`appointment-status ${estadoClass[cita.estado] || 'appointment-default'}`}>
              {formatStatus(cita.estado)}
            </span>
          </div>

          <div className="appointment-info-grid">
            <div>
              <span>Sede</span>
              <strong>{cita.sede || `Sede ${cita.id_sede}`}</strong>
            </div>
            <div>
              <span>Servicio</span>
              <strong>{cita.servicio || `Servicio ${cita.id_servicio}`}</strong>
            </div>
            <div>
              <span>Horario</span>
              <strong>{formatDate(cita.inicio_slot)}</strong>
            </div>
          </div>

          <div className="appointment-next-step">
            <i className="bi bi-info-circle" />
            <span>{nextStep(cita)}</span>
          </div>

          <div className="appointment-actions">
            <button className="btn btn-sm btn-light rounded-pill fw-semibold" type="button" onClick={() => onDetalle(cita.id_cita)}>
              <i className="bi bi-eye me-1" />
              Detalle
            </button>
            {cita.estado === 'PENDIENTE' ? (
              <button
                className="btn btn-sm btn-outline-primary rounded-pill fw-semibold"
                type="button"
                onClick={() => onConfirmar(cita)}
              >
                <i className="bi bi-telephone-check me-1" />
                Confirmar cita
              </button>
            ) : null}
            {cita.estado === 'CONFIRMADA' ? (
              <Link className="btn btn-sm btn-outline-primary rounded-pill fw-semibold" to="/ingreso">
                <i className="bi bi-person-check me-1" />
                Registrar llegada
              </Link>
            ) : null}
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
