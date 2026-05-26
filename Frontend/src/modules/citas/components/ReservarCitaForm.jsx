import { useState } from 'react';

const initialForm = {
  id_paciente: '',
  id_sede: '',
  id_servicio: '',
  id_especialidad: '',
  id_slot: '',
  canal: 'WEB',
};

const initialPatientForm = {
  dpi_o_documento: '',
  nombres: '',
  apellidos: '',
  fecha_nacimiento: '',
  sexo: '',
  telefono: '',
  correo: '',
};

const requiredFields = ['id_paciente', 'id_sede', 'id_servicio', 'id_especialidad', 'id_slot'];
const requiredPatientFields = ['nombres', 'apellidos', 'fecha_nacimiento', 'sexo'];

function normalizeSearch(value) {
  return String(value || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim();
}

export function ReservarCitaForm({ especialidades, loading, onEspecialidadChange, onPacienteCreate, onSedeServicioChange, onSubmit, pacientes, sedes, servicios, slots }) {
  const [form, setForm] = useState(initialForm);
  const [patientForm, setPatientForm] = useState(initialPatientForm);
  const [errores, setErrores] = useState({});
  const [patientErrors, setPatientErrors] = useState({});
  const [pacienteQuery, setPacienteQuery] = useState('');
  const [showPatientForm, setShowPatientForm] = useState(false);

  const selectedPaciente = pacientes.find((paciente) => String(paciente.id_paciente) === String(form.id_paciente));
  const queryTokens = normalizeSearch(pacienteQuery).split(/\s+/).filter(Boolean);
  const pacientesFiltrados = pacientes
    .filter((paciente) => {
      if (!queryTokens.length) return false;
      const text = normalizeSearch(`${paciente.nombre_completo} ${paciente.codigo_paciente}`);
      return queryTokens.every((token) => text.includes(token));
    })
    .slice(0, 8);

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

  function seleccionarPaciente(paciente) {
    setForm((current) => ({ ...current, id_paciente: String(paciente.id_paciente) }));
    setPacienteQuery(paciente.nombre_completo);
    setShowPatientForm(false);
    setErrores((current) => ({ ...current, id_paciente: '' }));
  }

  function handlePatientChange(event) {
    const { name, value } = event.target;
    setPatientForm((current) => ({ ...current, [name]: value }));
    setPatientErrors((current) => ({ ...current, [name]: '' }));
  }

  function validatePatient() {
    const next = {};
    requiredPatientFields.forEach((field) => {
      if (!String(patientForm[field]).trim()) {
        next[field] = 'Campo requerido';
      }
    });
    setPatientErrors(next);
    return Object.keys(next).length === 0;
  }

  async function handlePatientSubmit(event) {
    event.preventDefault();
    if (!validatePatient() || !onPacienteCreate) return;

    const paciente = await onPacienteCreate({
      ...patientForm,
      dpi_o_documento: patientForm.dpi_o_documento || null,
      telefono: patientForm.telefono || null,
      correo: patientForm.correo || null,
      direccion: null,
      es_embarazada: false,
      tiene_discapacidad: false,
      es_adulto_mayor: false,
    });

    if (paciente) {
      seleccionarPaciente(paciente);
      setPatientForm(initialPatientForm);
      setPatientErrors({});
    }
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
    <form className="appointment-create-form" onSubmit={handleSubmit} noValidate>
      <div className="form-step">
        <span>1</span>
        <div>
          <strong>Paciente</strong>
          <small>Busca por nombre o código y selecciona a quién se atenderá.</small>
        </div>
      </div>

      <div>
        <label className="form-label fw-semibold" htmlFor="buscar_paciente">Buscar paciente</label>
        <div className="patient-search-box">
          <i className="bi bi-search" />
          <input
            id="buscar_paciente"
            type="search"
            placeholder="Escribe nombre, apellido o código"
            value={pacienteQuery}
            onChange={(event) => {
              setPacienteQuery(event.target.value);
              setForm((current) => ({ ...current, id_paciente: '' }));
            }}
          />
        </div>
      </div>

      <div className={`patient-results ${errores.id_paciente ? 'has-error' : ''}`}>
        {selectedPaciente ? (
          <div className="selected-patient-card">
            <span>
              <i className="bi bi-person-check-fill" />
            </span>
            <div>
              <strong>{selectedPaciente.nombre_completo}</strong>
              <small>{selectedPaciente.codigo_paciente}</small>
            </div>
            <button type="button" onClick={() => setForm((current) => ({ ...current, id_paciente: '' }))}>
              Cambiar
            </button>
          </div>
        ) : queryTokens.length ? (
          pacientesFiltrados.length ? (
            pacientesFiltrados.map((paciente) => (
              <button key={paciente.id_paciente} className="patient-result-item" type="button" onClick={() => seleccionarPaciente(paciente)}>
                <span>
                  <i className="bi bi-person" />
                </span>
                <div>
                  <strong>{paciente.nombre_completo}</strong>
                  <small>{paciente.codigo_paciente}</small>
                </div>
              </button>
            ))
          ) : (
            <p className="patient-empty-result">No se encontraron pacientes con ese criterio.</p>
          )
        ) : (
          <p className="patient-empty-result">Escribe al menos una parte del nombre, apellido o código.</p>
        )}
        {errores.id_paciente ? <div className="invalid-feedback d-block">{errores.id_paciente}</div> : null}
      </div>

      <button className="patient-create-toggle" type="button" onClick={() => setShowPatientForm((current) => !current)}>
        <i className="bi bi-person-plus" />
        {showPatientForm ? 'Ocultar registro de paciente' : 'Registrar nuevo paciente'}
      </button>

      {showPatientForm ? (
        <div className="inline-patient-form">
          <div className="inline-patient-header">
            <strong>Nuevo paciente</strong>
            <small>Registra los datos mínimos para poder agendar la cita.</small>
          </div>
          <div className="appointment-form-grid">
            <label className="field-block">
              <span>Nombres</span>
              <input className={`form-control rounded-4 mt-1 ${patientErrors.nombres ? 'is-invalid' : ''}`} name="nombres" value={patientForm.nombres} onChange={handlePatientChange} />
              {patientErrors.nombres ? <div className="invalid-feedback">{patientErrors.nombres}</div> : null}
            </label>
            <label className="field-block">
              <span>Apellidos</span>
              <input className={`form-control rounded-4 mt-1 ${patientErrors.apellidos ? 'is-invalid' : ''}`} name="apellidos" value={patientForm.apellidos} onChange={handlePatientChange} />
              {patientErrors.apellidos ? <div className="invalid-feedback">{patientErrors.apellidos}</div> : null}
            </label>
            <label className="field-block">
              <span>DPI o documento</span>
              <input className="form-control rounded-4 mt-1" name="dpi_o_documento" value={patientForm.dpi_o_documento} onChange={handlePatientChange} />
            </label>
            <label className="field-block">
              <span>Fecha nacimiento</span>
              <input className={`form-control rounded-4 mt-1 ${patientErrors.fecha_nacimiento ? 'is-invalid' : ''}`} name="fecha_nacimiento" type="date" value={patientForm.fecha_nacimiento} onChange={handlePatientChange} />
              {patientErrors.fecha_nacimiento ? <div className="invalid-feedback">{patientErrors.fecha_nacimiento}</div> : null}
            </label>
            <label className="field-block">
              <span>Sexo</span>
              <select className={`form-select rounded-4 mt-1 ${patientErrors.sexo ? 'is-invalid' : ''}`} name="sexo" value={patientForm.sexo} onChange={handlePatientChange}>
                <option value="">Selecciona</option>
                <option value="M">Masculino</option>
                <option value="F">Femenino</option>
                <option value="O">Otro</option>
              </select>
              {patientErrors.sexo ? <div className="invalid-feedback">{patientErrors.sexo}</div> : null}
            </label>
            <label className="field-block">
              <span>Teléfono</span>
              <input className="form-control rounded-4 mt-1" name="telefono" value={patientForm.telefono} onChange={handlePatientChange} />
            </label>
            <label className="field-block">
              <span>Correo</span>
              <input className="form-control rounded-4 mt-1" name="correo" type="email" value={patientForm.correo} onChange={handlePatientChange} />
            </label>
          </div>
          <button className="btn btn-outline-primary rounded-pill fw-bold" type="button" disabled={loading} onClick={handlePatientSubmit}>
            <i className="bi bi-person-plus me-2" />
            Guardar paciente
          </button>
        </div>
      ) : null}

      <div className="form-step">
        <span>2</span>
        <div>
          <strong>Atención</strong>
          <small>Indica sede, especialidad y servicio para ver horarios disponibles.</small>
        </div>
      </div>

      <div className="appointment-form-grid">
      <div>
        <label className="form-label fw-semibold" htmlFor="id_sede">Sede</label>
        <select id="id_sede" name="id_sede" className={`form-select rounded-4 ${errores.id_sede ? 'is-invalid' : ''}`} value={form.id_sede} onChange={handleChange}>
          <option value="">Selecciona sede</option>
          {sedes.map((sede) => <option key={sede.id_sede} value={sede.id_sede}>{sede.nombre}</option>)}
        </select>
        {errores.id_sede ? <div className="invalid-feedback">{errores.id_sede}</div> : null}
      </div>

      <div>
        <label className="form-label fw-semibold" htmlFor="id_especialidad">Especialidad</label>
        <select id="id_especialidad" name="id_especialidad" className={`form-select rounded-4 ${errores.id_especialidad ? 'is-invalid' : ''}`} value={form.id_especialidad} onChange={handleChange}>
          <option value="">Selecciona especialidad</option>
          {especialidades.map((especialidad) => <option key={especialidad.id_especialidad} value={especialidad.id_especialidad}>{especialidad.nombre}</option>)}
        </select>
        {errores.id_especialidad ? <div className="invalid-feedback">{errores.id_especialidad}</div> : null}
      </div>

      <div>
        <label className="form-label fw-semibold" htmlFor="id_servicio">Servicio</label>
        <select id="id_servicio" name="id_servicio" className={`form-select rounded-4 ${errores.id_servicio ? 'is-invalid' : ''}`} value={form.id_servicio} onChange={handleChange}>
          <option value="">Selecciona servicio</option>
          {servicios.map((servicio) => <option key={servicio.id_servicio} value={servicio.id_servicio}>{servicio.nombre}</option>)}
        </select>
        {errores.id_servicio ? <div className="invalid-feedback">{errores.id_servicio}</div> : null}
      </div>

      <div>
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
      </div>

      <div className="appointment-submit-row">
        <button className="btn btn-primary rounded-pill fw-bold px-4 w-100" type="submit" disabled={loading}>
          <i className="bi bi-calendar2-plus me-2" />
          Crear nueva cita
        </button>
      </div>
    </form>
  );
}
