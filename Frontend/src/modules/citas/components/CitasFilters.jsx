export function CitasFilters({ filtros, onChange, onSubmit, onClear, servicios }) {
  function handleChange(event) {
    const { name, value } = event.target;
    onChange({ ...filtros, [name]: value });
  }

  return (
    <form className="filters-bar" onSubmit={onSubmit}>
      <div>
        <label className="form-label" htmlFor="filtro_estado">Estado</label>
        <select id="filtro_estado" name="estado" className="form-select rounded-pill" value={filtros.estado} onChange={handleChange}>
          <option value="">Todos</option>
          <option value="PENDIENTE">Pendiente</option>
          <option value="CONFIRMADA">Confirmada</option>
          <option value="CANCELADA">Cancelada</option>
          <option value="REPROGRAMADA">Reprogramada</option>
          <option value="EXPIRADA">Expirada</option>
        </select>
      </div>
      <div>
        <label className="form-label" htmlFor="filtro_fecha">Fecha</label>
        <input id="filtro_fecha" name="fecha" type="date" className="form-control rounded-pill" value={filtros.fecha} onChange={handleChange} />
      </div>
      <div>
        <label className="form-label" htmlFor="filtro_servicio">Servicio</label>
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
        <button className="btn btn-primary rounded-pill fw-bold" type="submit">
          <i className="bi bi-search me-2" />
          Filtrar
        </button>
        <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={onClear}>
          Limpiar
        </button>
      </div>
    </form>
  );
}
