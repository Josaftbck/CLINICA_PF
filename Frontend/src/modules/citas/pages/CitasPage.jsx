import { useEffect, useMemo, useState } from 'react';

import { CitaActionPanel } from '../components/CitaActionPanel.jsx';
import { CitasFilters } from '../components/CitasFilters.jsx';
import { CitasList } from '../components/CitasList.jsx';
import { ReservarCitaForm } from '../components/ReservarCitaForm.jsx';
import { listarEspecialidades, listarSedes, listarServicios } from '../services/catalogosService.js';
import { crearPaciente } from '../../pacientes/services/pacientesService.js';
import {
  cancelarCita,
  confirmarCita,
  listarCitas,
  listarPacientesParaCitas,
  listarSlotsDisponibles,
  obtenerCita,
  reprogramarCita,
  reservarCita,
} from '../services/citasService.js';
import { getCitaErrorMessage } from '../utils/errorMessages.js';

const initialFilters = {
  estado: '',
  fecha: '',
  id_servicio: '',
  q: '',
};

function sameDate(dateValue, filterDate) {
  if (!filterDate) return true;
  if (!dateValue) return false;
  return new Date(dateValue).toISOString().slice(0, 10) === filterDate;
}

function normalizeSearch(value) {
  return String(value || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim();
}

export function CitasPage() {
  const [citas, setCitas] = useState([]);
  const [sedes, setSedes] = useState([]);
  const [especialidades, setEspecialidades] = useState([]);
  const [servicios, setServicios] = useState([]);
  const [slots, setSlots] = useState([]);
  const [pacientes, setPacientes] = useState([]);
  const [detalle, setDetalle] = useState(null);
  const [action, setAction] = useState(null);
  const [selectedCita, setSelectedCita] = useState(null);
  const [filtros, setFiltros] = useState(initialFilters);
  const [mensaje, setMensaje] = useState(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    cargarDatosIniciales();
  }, []);

  const citasFiltradas = useMemo(
    () =>
      citas.filter((cita) => {
        const estadoOk = filtros.estado ? cita.estado === filtros.estado : true;
        const servicioOk = filtros.id_servicio ? cita.id_servicio === Number(filtros.id_servicio) : true;
        const fechaOk = sameDate(cita.inicio_slot, filtros.fecha);
        const queryTokens = normalizeSearch(filtros.q).split(/\s+/).filter(Boolean);
        const queryOk = queryTokens.length
          ? queryTokens.every((token) =>
              normalizeSearch(`${cita.paciente || ''} ${cita.codigo_cita || ''} ${cita.servicio || ''}`).includes(token),
            )
          : true;
        return estadoOk && servicioOk && fechaOk && queryOk;
      }),
    [citas, filtros],
  );

  const statusCounts = useMemo(
    () =>
      citas.reduce(
        (acc, cita) => ({
          ...acc,
          TODAS: acc.TODAS + 1,
          [cita.estado]: (acc[cita.estado] || 0) + 1,
        }),
        { TODAS: 0 },
      ),
    [citas],
  );

  function showSuccess(text) {
    setMensaje({ type: 'success', text });
  }

  function showError(error) {
    setMensaje({ type: 'danger', text: getCitaErrorMessage(error) });
  }

  async function cargarDatosIniciales() {
    setLoading(true);
    try {
      const [citasData, sedesData, especialidadesData, serviciosData, slotsData, pacientesData] = await Promise.all([
        listarCitas(),
        listarSedes(),
        listarEspecialidades(),
        listarServicios(),
        listarSlotsDisponibles(),
        listarPacientesParaCitas(),
      ]);
      setCitas(citasData);
      setSedes(sedesData);
      setEspecialidades(especialidadesData);
      setServicios(serviciosData);
      setSlots(slotsData);
      setPacientes(pacientesData);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function cargarServiciosPorEspecialidad(idEspecialidad) {
    try {
      const data = await listarServicios(idEspecialidad ? { id_especialidad: idEspecialidad } : {});
      setServicios(data);
    } catch (error) {
      showError(error);
    }
  }

  async function cargarSlots(idSede, idServicio) {
    try {
      const data = await listarSlotsDisponibles({
        ...(idSede ? { id_sede: idSede } : {}),
        ...(idServicio ? { id_servicio: idServicio } : {}),
      });
      setSlots(data);
    } catch (error) {
      showError(error);
    }
  }

  async function refrescarCitas() {
    const data = await listarCitas();
    setCitas(data);
  }

  async function handleDetalle(citaId) {
    setLoading(true);
    setMensaje(null);
    try {
      const data = await obtenerCita(citaId);
      setDetalle(data);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  function openAction(nextAction, cita) {
    setAction(nextAction);
    setSelectedCita(cita);
    setDetalle(null);
    setMensaje(null);
  }

  function closeAction() {
    setAction(null);
    setSelectedCita(null);
  }

  async function handleReservar(payload) {
    setLoading(true);
    setMensaje(null);
    try {
      const cita = await reservarCita(payload);
      await refrescarCitas();
      await cargarSlots(payload.id_sede, payload.id_servicio);
      showSuccess(`Cita ${cita.codigo_cita} reservada correctamente.`);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function handleCrearPaciente(payload) {
    setLoading(true);
    setMensaje(null);
    try {
      const nuevoPaciente = await crearPaciente(payload);
      const pacientesData = await listarPacientesParaCitas();
      setPacientes(pacientesData);
      const idPaciente = nuevoPaciente.IdPaciente ?? nuevoPaciente.id_paciente;
      const pacienteNormalizado = pacientesData.find((paciente) => paciente.id_paciente === Number(idPaciente));
      showSuccess('Paciente registrado correctamente. Ya puedes continuar con la cita.');
      return pacienteNormalizado || {
        id_paciente: Number(idPaciente),
        codigo_paciente: nuevoPaciente.CodigoPaciente || nuevoPaciente.codigo_paciente || 'Nuevo paciente',
        nombre_completo: `${payload.nombres} ${payload.apellidos}`,
      };
    } catch (error) {
      showError(error);
      return null;
    } finally {
      setLoading(false);
    }
  }

  async function handleConfirmar(idCita, payload) {
    setLoading(true);
    setMensaje(null);
    try {
      const response = await confirmarCita(idCita, payload);
      await refrescarCitas();
      closeAction();
      showSuccess(response.mensaje || 'Cita confirmada.');
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function handleCancelar(idCita, payload) {
    setLoading(true);
    setMensaje(null);
    try {
      const response = await cancelarCita(idCita, payload);
      await refrescarCitas();
      closeAction();
      showSuccess(response.mensaje || 'Cita cancelada.');
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function handleReprogramar(idCita, payload) {
    setLoading(true);
    setMensaje(null);
    try {
      await reprogramarCita(idCita, payload);
      await refrescarCitas();
      await cargarSlots(payload.id_sede, payload.id_servicio);
      closeAction();
      showSuccess('Cita reprogramada correctamente.');
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  function handleFilterSubmit(event) {
    event.preventDefault();
  }

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Agenda</p>
          <h2>Citas de pacientes</h2>
          <p>Crea citas, encuentra pacientes y da seguimiento al estado de cada atención.</p>
        </div>
        <div className="heading-icon">
          <i className="bi bi-calendar2-heart-fill" />
        </div>
      </div>

      <div className="appointments-command-bar">
        <a className="btn btn-primary rounded-pill fw-bold" href="#crear-cita">
          <i className="bi bi-calendar2-plus me-2" />
          Crear nueva cita
        </a>
        <a className="btn btn-light rounded-pill fw-semibold" href="#buscar-citas">
          <i className="bi bi-search me-2" />
          Buscar cita o paciente
        </a>
        <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={cargarDatosIniciales} disabled={loading}>
          <i className="bi bi-arrow-clockwise me-2" />
          Actualizar
        </button>
      </div>

      {mensaje ? (
        <div className={`alert alert-${mensaje.type} rounded-4`}>
          <i className={`bi ${mensaje.type === 'success' ? 'bi-check-circle' : 'bi-exclamation-triangle'} me-2`} />
          {mensaje.text}
        </div>
      ) : null}

      <div className="appointment-flow">
        <article>
          <span>1</span>
          <div>
            <strong>Agendar cita</strong>
            <small>Se reserva horario para el paciente.</small>
          </div>
        </article>
        <article>
          <span>2</span>
          <div>
            <strong>Confirmar cita</strong>
            <small>Recepción valida por llamada o contacto previo.</small>
          </div>
        </article>
        <article>
          <span>3</span>
          <div>
            <strong>Registrar llegada</strong>
            <small>Cuando el paciente se presenta, se genera turno.</small>
          </div>
        </article>
        <article>
          <span>4</span>
          <div>
            <strong>Atender paciente</strong>
            <small>El turno se llama y pasa a consulta.</small>
          </div>
        </article>
      </div>

      <div className="appointments-workspace">
        <aside className="soft-card new-appointment-panel" id="crear-cita">
          <div className="section-header">
            <div>
            <h3 className="card-title">
              <i className="bi bi-calendar2-plus me-2" />
              Nueva cita
            </h3>
              <p>Selecciona paciente, servicio y horario disponible.</p>
            </div>
          </div>
            <ReservarCitaForm
              especialidades={especialidades}
              loading={loading}
              onEspecialidadChange={cargarServiciosPorEspecialidad}
              onPacienteCreate={handleCrearPaciente}
              onSedeServicioChange={cargarSlots}
              onSubmit={handleReservar}
              pacientes={pacientes}
              sedes={sedes}
              servicios={servicios}
              slots={slots}
            />
        </aside>

        <section className="soft-card appointments-panel" id="buscar-citas">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">
                  <i className="bi bi-funnel me-2" />
                  Buscar y dar seguimiento
                </h3>
                <p>{loading ? 'Cargando información...' : `${citasFiltradas.length} cita(s) visibles`}</p>
              </div>
            </div>
            <CitasFilters
              filtros={filtros}
              onChange={setFiltros}
              onClear={() => setFiltros(initialFilters)}
              onSubmit={handleFilterSubmit}
              servicios={servicios}
              statusCounts={statusCounts}
            />

          <div className="appointments-scroll">
            <CitasList
              citas={citasFiltradas}
              onCancelar={(cita) => openAction('cancelar', cita)}
              onConfirmar={(cita) => openAction('confirmar', cita)}
              onDetalle={handleDetalle}
              onReprogramar={(cita) => openAction('reprogramar', cita)}
            />
          </div>

            {detalle ? (
              <div className="detail-panel mt-4">
                <div className="detail-header">
                  <h4>Detalle de cita #{detalle.id_cita}</h4>
                  <button className="btn btn-sm btn-light rounded-circle" type="button" onClick={() => setDetalle(null)}>
                    <i className="bi bi-x-lg" />
                  </button>
                </div>
                <div className="detail-grid">
                  <p><strong>Paciente:</strong> {detalle.paciente}</p>
                  <p><strong>Estado:</strong> {detalle.estado}</p>
                  <p><strong>Sede:</strong> {detalle.sede}</p>
                  <p><strong>Servicio:</strong> {detalle.servicio}</p>
                  <p><strong>Especialidad:</strong> {detalle.especialidad}</p>
                  <p><strong>Horario:</strong> {detalle.inicio_slot ? new Date(detalle.inicio_slot).toLocaleString() : 'N/A'}</p>
                </div>
              </div>
            ) : null}
        </section>
      </div>

      <CitaActionPanel
        action={action}
        cita={selectedCita}
        loading={loading}
        onClose={closeAction}
        onConfirmCancel={handleCancelar}
        onConfirmConfirm={handleConfirmar}
        onConfirmReprogram={handleReprogramar}
        onLoadSlots={cargarSlots}
        sedes={sedes}
        servicios={servicios}
        slots={slots}
      />
    </div>
  );
}
