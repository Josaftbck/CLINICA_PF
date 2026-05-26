const statusOptions = [
  ['', 'Todas las citas'],
  ['PENDIENTE', 'Pendientes de confirmar'],
  ['CONFIRMADA', 'Confirmadas'],
  ['REPROGRAMADA', 'Reprogramadas'],
  ['CANCELADA', 'Canceladas'],
];

export function CitasFilters({ filtros, onChange, onSubmit, onClear, servicios, statusCounts = {} }) {
  function handleChange(event) {
    const { name, value } = event.target;
    onChange({ ...filtros, [name]: value });
  }

  function setEstado(estado) {
    onChange({ ...filtros, estado });
  }

  return (
    <form className="appointment-filters" onSubmit={onSubmit}>
      <div className="status-tabs" aria-label="Estado de citas">
        {statusOptions.map(([value, label]) => (
          <button
            key={label}
            className={filtros.estado === value ? 'active' : ''}
            type="button"
            onClick={() => setEstado(value)}
          >
            <span>{label}</span>
            <strong>{statusCounts[value || 'TODAS'] ?? 0}</strong>
          </button>
        ))}
      </div>

      <div className="filters-bar">
      <div className="filter-search">
        <label className="form-label" htmlFor="filtro_q">Buscar paciente o cita</label>
        <div className="patient-search-box">
          <i className="bi bi-search" />
          <input
            id="filtro_q"
            name="q"
            type="search"
            placeholder="Nombre, apellido o código"
            value={filtros.q}
            onChange={handleChange}
          />
        </div>
      </div>
      <div>
        <label className="form-label" htmlFor="filtro_fecha">Día de cita</label>
        <input id="filtro_fecha" name="fecha" type="date" className="form-control rounded-pill" value={filtros.fecha} onChange={handleChange} />
      </div>
      <div>
        <label className="form-label" htmlFor="filtro_servicio">Área o servicio</label>
        <select id="filtro_servicio" name="id_servicio" className="form-select rounded-pill" value={filtros.id_servicio} onChange={handleChange}>
          <option value="">Todos</option>
          {servicios.map((servicio) => (
            <option key={servicio.id_servicio} value={servicio.id_servicio}>
              {servicio.nombre}
            </option>
          ))}
        </select>
      </div>
      <div className="filters-actions">
        <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={onClear}>
          Limpiar
        </button>
      </div>
      </div>
    </form>
  );
}
