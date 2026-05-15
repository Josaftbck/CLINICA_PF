import { useEffect, useMemo, useState } from 'react';

import { CitaActionPanel } from '../components/CitaActionPanel.jsx';
import { CitasFilters } from '../components/CitasFilters.jsx';
import { CitasList } from '../components/CitasList.jsx';
import { ReservarCitaForm } from '../components/ReservarCitaForm.jsx';
import { listarEspecialidades, listarSedes, listarServicios } from '../services/catalogosService.js';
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
};

function sameDate(dateValue, filterDate) {
  if (!filterDate) return true;
  if (!dateValue) return false;
  return new Date(dateValue).toISOString().slice(0, 10) === filterDate;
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
        return estadoOk && servicioOk && fechaOk;
      }),
    [citas, filtros],
  );

  const stats = useMemo(
    () => ({
      total: citasFiltradas.length,
      pendientes: citasFiltradas.filter((cita) => cita.estado === 'PENDIENTE').length,
      confirmadas: citasFiltradas.filter((cita) => cita.estado === 'CONFIRMADA').length,
    }),
    [citasFiltradas],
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
          <p>Programa, confirma, cancela o reprograma citas de forma sencilla.</p>
        </div>
        <div className="heading-icon">
          <i className="bi bi-calendar2-heart-fill" />
        </div>
      </div>

      <div className="row g-3 mb-4">
        <div className="col-12 col-md-4">
          <div className="stat-card">
            <i className="bi bi-calendar-check" />
            <span>Citas encontradas</span>
            <strong>{stats.total}</strong>
          </div>
        </div>
        <div className="col-12 col-md-4">
          <div className="stat-card">
            <i className="bi bi-hourglass-split" />
            <span>Pendientes</span>
            <strong>{stats.pendientes}</strong>
          </div>
        </div>
        <div className="col-12 col-md-4">
          <div className="stat-card">
            <i className="bi bi-patch-check" />
            <span>Confirmadas</span>
            <strong>{stats.confirmadas}</strong>
          </div>
        </div>
      </div>

      {mensaje ? (
        <div className={`alert alert-${mensaje.type} rounded-4`}>
          <i className={`bi ${mensaje.type === 'success' ? 'bi-check-circle' : 'bi-exclamation-triangle'} me-2`} />
          {mensaje.text}
        </div>
      ) : null}

      <div className="row g-4">
        <div className="col-12 col-xl-4">
          <div className="soft-card sticky-panel">
            <h3 className="card-title">
              <i className="bi bi-calendar2-plus me-2" />
              Nueva cita
            </h3>
            <ReservarCitaForm
              especialidades={especialidades}
              loading={loading}
              onEspecialidadChange={cargarServiciosPorEspecialidad}
              onSedeServicioChange={cargarSlots}
              onSubmit={handleReservar}
              pacientes={pacientes}
              sedes={sedes}
              servicios={servicios}
              slots={slots}
            />
          </div>
        </div>

        <div className="col-12 col-xl-8">
          <div className="soft-card mb-4">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">
                  <i className="bi bi-funnel me-2" />
                  Buscar citas
                </h3>
                <p>Filtra por estado, fecha o servicio.</p>
              </div>
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={cargarDatosIniciales} disabled={loading}>
                <i className="bi bi-arrow-clockwise me-2" />
                Actualizar
              </button>
            </div>
            <CitasFilters
              filtros={filtros}
              onChange={setFiltros}
              onClear={() => setFiltros(initialFilters)}
              onSubmit={handleFilterSubmit}
              servicios={servicios}
            />
          </div>

          <div className="soft-card">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">
                  <i className="bi bi-list-check me-2" />
                  Citas
                </h3>
                <p>{loading ? 'Cargando información...' : `${citasFiltradas.length} cita(s) encontradas`}</p>
              </div>
            </div>
            <CitasList
              citas={citasFiltradas}
              onCancelar={(cita) => openAction('cancelar', cita)}
              onConfirmar={(cita) => openAction('confirmar', cita)}
              onDetalle={handleDetalle}
              onReprogramar={(cita) => openAction('reprogramar', cita)}
            />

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
          </div>
        </div>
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
