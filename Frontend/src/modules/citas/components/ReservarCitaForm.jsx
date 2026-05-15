import { useState } from 'react';

const initialForm = {
  id_paciente: '',
  id_sede: '',
  id_servicio: '',
  id_especialidad: '',
  id_slot: '',
  canal: 'WEB',
};

const requiredFields = ['id_paciente', 'id_sede', 'id_servicio', 'id_especialidad', 'id_slot'];

export function ReservarCitaForm({ especialidades, loading, onEspecialidadChange, onSedeServicioChange, onSubmit, pacientes, sedes, servicios, slots }) {
  const [form, setForm] = useState(initialForm);
  const [errores, setErrores] = useState({});

  function handleChange(event) {
    const { name, value } = event.target;
    setForm((current) => {
      const next = { ...current, [name]: value };
      if (name === 'id_especialidad') {
        next.id_servicio = '';
        next.id_slot = '';
        onEspecialidadChange(value ? Number(value) : null);
      }
      if (name === 'id_sede' || name === 'id_servicio') {
        next.id_slot = '';
        const sede = name === 'id_sede' ? value : next.id_sede;
        const servicio = name === 'id_servicio' ? value : next.id_servicio;
        onSedeServicioChange(sede ? Number(sede) : null, servicio ? Number(servicio) : null);
      }
      return next;
    });
    setErrores((current) => ({ ...current, [name]: '' }));
  }

  function validar() {
    const next = {};
    requiredFields.forEach((field) => {
      if (!String(form[field]).trim()) {
        next[field] = 'Campo requerido';
      }
    });
    setErrores(next);
    return Object.keys(next).length === 0;
  }

  async function handleSubmit(event) {
    event.preventDefault();
    if (!validar()) return;

    await onSubmit({
      codigo_cita: `CITA-${Date.now()}`,
      id_paciente: Number(form.id_paciente),
      id_sede: Number(form.id_sede),
      id_servicio: Number(form.id_servicio),
      id_especialidad: Number(form.id_especialidad),
      id_medico: null,
      id_slot: Number(form.id_slot),
      canal: form.canal.trim() || 'WEB',
    });
  }

  return (
    <form className="row g-3" onSubmit={handleSubmit} noValidate>
      <div className="col-12">
        <label className="form-label fw-semibold" htmlFor="id_paciente">Paciente</label>
        <select id="id_paciente" name="id_paciente" className={`form-select rounded-4 ${errores.id_paciente ? 'is-invalid' : ''}`} value={form.id_paciente} onChange={handleChange}>
          <option value="">Selecciona paciente</option>
          {pacientes.map((paciente) => (
            <option key={paciente.id_paciente} value={paciente.id_paciente}>
              {paciente.nombre_completo} - {paciente.codigo_paciente}
            </option>
          ))}
        </select>
        {errores.id_paciente ? <div className="invalid-feedback">{errores.id_paciente}</div> : null}
      </div>

      <div className="col-12 col-md-6">
        <label className="form-label fw-semibold" htmlFor="id_sede">Sede</label>
        <select id="id_sede" name="id_sede" className={`form-select rounded-4 ${errores.id_sede ? 'is-invalid' : ''}`} value={form.id_sede} onChange={handleChange}>
          <option value="">Selecciona sede</option>
          {sedes.map((sede) => <option key={sede.id_sede} value={sede.id_sede}>{sede.nombre}</option>)}
        </select>
        {errores.id_sede ? <div className="invalid-feedback">{errores.id_sede}</div> : null}
      </div>

      <div className="col-12 col-md-6">
        <label className="form-label fw-semibold" htmlFor="id_especialidad">Especialidad</label>
        <select id="id_especialidad" name="id_especialidad" className={`form-select rounded-4 ${errores.id_especialidad ? 'is-invalid' : ''}`} value={form.id_especialidad} onChange={handleChange}>
          <option value="">Selecciona especialidad</option>
          {especialidades.map((especialidad) => <option key={especialidad.id_especialidad} value={especialidad.id_especialidad}>{especialidad.nombre}</option>)}
        </select>
        {errores.id_especialidad ? <div className="invalid-feedback">{errores.id_especialidad}</div> : null}
      </div>

      <div className="col-12 col-md-6">
        <label className="form-label fw-semibold" htmlFor="id_servicio">Servicio</label>
        <select id="id_servicio" name="id_servicio" className={`form-select rounded-4 ${errores.id_servicio ? 'is-invalid' : ''}`} value={form.id_servicio} onChange={handleChange}>
          <option value="">Selecciona servicio</option>
          {servicios.map((servicio) => <option key={servicio.id_servicio} value={servicio.id_servicio}>{servicio.nombre}</option>)}
        </select>
        {errores.id_servicio ? <div className="invalid-feedback">{errores.id_servicio}</div> : null}
      </div>

      <div className="col-12 col-md-6">
        <label className="form-label fw-semibold" htmlFor="id_slot">Horario disponible</label>
        <select id="id_slot" name="id_slot" className={`form-select rounded-4 ${errores.id_slot ? 'is-invalid' : ''}`} value={form.id_slot} onChange={handleChange}>
          <option value="">Selecciona horario</option>
          {slots.map((slot) => (
            <option key={slot.id_slot} value={slot.id_slot}>
              {new Date(slot.inicio_slot).toLocaleString()} - {slot.cupos_disponibles} cupos
            </option>
          ))}
        </select>
        {errores.id_slot ? <div className="invalid-feedback">{errores.id_slot}</div> : null}
      </div>

      <div className="col-12 col-md-6">
        <label className="form-label fw-semibold" htmlFor="canal">Canal</label>
        <input id="canal" name="canal" className="form-control rounded-4" value={form.canal} onChange={handleChange} />
      </div>

      <div className="col-12">
        <button className="btn btn-primary rounded-pill fw-bold px-4" type="submit" disabled={loading}>
          <i className="bi bi-calendar2-plus me-2" />
          Reservar cita
        </button>
      </div>
    </form>
  );
}
