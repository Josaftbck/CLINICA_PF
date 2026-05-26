import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';

import { useAuth } from '../../../context/AuthContext.jsx';
import { listarSedes, listarServicios } from '../../citas/services/catalogosService.js';
import { listarCitas } from '../../citas/services/citasService.js';
import {
  finalizarTurno,
  generarTurno,
  llamarSiguienteTurno,
  listarPrioridadesTurno,
  listarTurnos,
  obtenerPantallaCola,
} from '../services/turnosService.js';
import { getTurnoErrorMessage } from '../utils/errorMessages.js';

const initialFilters = {
  estado: '',
  id_sede: '',
  id_servicio: '',
};

const initialForm = {
  id_cita: '',
  id_paciente: '',
  id_sede: '',
  id_servicio: '',
  id_prioridad: '',
  motivo_especial: '',
};

const estadosTurno = ['EN_COLA', 'LLAMADO', 'EN_ATENCION', 'FINALIZADO', 'NO_SHOW', 'CANCELADO'];

const statusClass = {
  EN_COLA: 'appointment-pending',
  LLAMADO: 'appointment-confirmed',
  EN_ATENCION: 'appointment-confirmed',
  FINALIZADO: 'appointment-default',
  NO_SHOW: 'appointment-expired',
  CANCELADO: 'appointment-cancelled',
};

const estadoLabel = {
  EN_COLA: 'En espera',
  LLAMADO: 'Llamado',
  EN_ATENCION: 'En atención',
  FINALIZADO: 'Finalizado',
  NO_SHOW: 'No presentado',
  CANCELADO: 'Cancelado',
};

function formatDate(value) {
  return value ? new Date(value).toLocaleString() : 'Sin fecha';
}

function buildTurnoNumber() {
  return `T-${Date.now()}`;
}

function TurnoActualNumero({ value }) {
  if (!value) {
    return <strong className="queue-current-number">--</strong>;
  }

  const parts = String(value).match(/^([A-Za-z]+-)(.+)$/);
  if (!parts) {
    return <strong className="queue-current-number">{value}</strong>;
  }

  return (
    <strong className="queue-current-number">
      <span>{parts[1]}</span>
      <b>{parts[2]}</b>
    </strong>
  );
}

function uuid() {
  if (window.crypto?.randomUUID) {
    return window.crypto.randomUUID();
  }
  return `00000000-0000-4000-8000-${String(Date.now()).padStart(12, '0').slice(-12)}`;
}

function TurnoCard({ onAbrirConsulta, onCancelar, onFinalizar, onNoShow, turno }) {
  const puedeFinalizar = turno.estado === 'EN_ATENCION';
  const puedeConfirmarAsistencia = turno.estado === 'LLAMADO';
  const puedeNoShow = ['LLAMADO', 'EN_ATENCION'].includes(turno.estado);
  const puedeCancelar = ['EN_COLA', 'LLAMADO', 'EN_ATENCION'].includes(turno.estado);

  return (
    <article className="appointment-card">
      <div className="appointment-main">
        <div className="appointment-icon">
          <i className="bi bi-ticket-perforated-fill" />
        </div>
        <div>
          <div className="appointment-title-row">
            <h3>{turno.numero_turno}</h3>
            <span className={`appointment-status ${statusClass[turno.estado] || 'appointment-default'}`}>
              {estadoLabel[turno.estado] || turno.estado}
            </span>
          </div>
          <p className="appointment-code">{turno.paciente || `Paciente ${turno.id_paciente}`}</p>
          <div className="appointment-meta">
            <span><i className="bi bi-hospital" />{turno.sede}</span>
            <span><i className="bi bi-clipboard2-pulse" />{turno.servicio}</span>
            <span><i className="bi bi-flag" />{turno.prioridad}</span>
            <span><i className="bi bi-clock" />{formatDate(turno.emitido_en)}</span>
          </div>
        </div>
      </div>

      <div className="appointment-actions">
        {puedeConfirmarAsistencia ? (
          <button
            className="btn btn-sm btn-outline-primary rounded-pill fw-semibold"
            type="button"
            onClick={() => onAbrirConsulta(turno)}
          >
            <i className="bi bi-person-check me-1" />
            Confirmar asistencia
          </button>
        ) : null}
        {puedeFinalizar ? (
          <button
            className="btn btn-sm btn-outline-primary rounded-pill fw-semibold"
            type="button"
            onClick={() => onFinalizar(turno)}
          >
            <i className="bi bi-check2-circle me-1" />
            Finalizar
          </button>
        ) : null}
        {puedeNoShow ? (
            <button
              className="btn btn-sm btn-light rounded-pill fw-semibold"
              type="button"
              onClick={() => onNoShow(turno)}
            >
              <i className="bi bi-person-x me-1" />
              No presentado
            </button>
        ) : null}
        {puedeCancelar ? (
          <button
            className="btn btn-sm btn-outline-danger rounded-pill fw-semibold"
            type="button"
            onClick={() => onCancelar(turno)}
          >
            <i className="bi bi-x-circle me-1" />
            Cancelar
          </button>
        ) : null}
      </div>
    </article>
  );
}

export function TurnosPage() {
  const { usuarioActual } = useAuth();
  const navigate = useNavigate();
  const [turnos, setTurnos] = useState([]);
  const [pantalla, setPantalla] = useState({ actual: null, proximos: [] });
  const [sedes, setSedes] = useState([]);
  const [servicios, setServicios] = useState([]);
  const [citasConfirmadas, setCitasConfirmadas] = useState([]);
  const [citasPendientes, setCitasPendientes] = useState([]);
  const [prioridades, setPrioridades] = useState([]);
  const [filtros, setFiltros] = useState(initialFilters);
  const [form, setForm] = useState(initialForm);
  const [mensaje, setMensaje] = useState(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    cargarDatosIniciales();
  }, []);

  useEffect(() => {
    if (!filtros.id_sede || !filtros.id_servicio) return undefined;

    window.localStorage.setItem(
      'clinicaPantallaEspera',
      JSON.stringify({ sedeId: filtros.id_sede, servicioId: filtros.id_servicio }),
    );
    cargarPantalla();
    const timer = window.setInterval(cargarPantalla, 5000);
    return () => window.clearInterval(timer);
  }, [filtros.id_sede, filtros.id_servicio]);

  const prioridadSeleccionada = useMemo(
    () => prioridades.find((prioridad) => prioridad.id_prioridad === Number(form.id_prioridad)),
    [prioridades, form.id_prioridad],
  );

  const stats = useMemo(
    () => ({
      total: turnos.length,
      enCola: turnos.filter((turno) => turno.estado === 'EN_COLA').length,
      llamados: turnos.filter((turno) => ['LLAMADO', 'EN_ATENCION'].includes(turno.estado)).length,
    }),
    [turnos],
  );

  const citasConTurnoActivo = useMemo(
    () => new Set(
      turnos
        .filter((turno) => turno.id_cita && ['GENERADO', 'EN_COLA', 'LLAMADO', 'EN_ATENCION'].includes(turno.estado))
        .map((turno) => turno.id_cita),
    ),
    [turnos],
  );

  const citasDisponibles = useMemo(
    () => citasConfirmadas.filter((cita) => !citasConTurnoActivo.has(cita.id_cita)),
    [citasConfirmadas, citasConTurnoActivo],
  );

  function showSuccess(text) {
    setMensaje({ type: 'success', text });
  }

  function showError(error) {
    setMensaje({ type: 'danger', text: getTurnoErrorMessage(error) });
  }

  async function cargarDatosIniciales() {
    setLoading(true);
    try {
      const [turnosData, sedesData, serviciosData, citasData, citasPendientesData, prioridadesData] = await Promise.all([
        listarTurnos(),
        listarSedes(),
        listarServicios(),
        listarCitas({ estado: 'CONFIRMADA' }),
        listarCitas({ estado: 'PENDIENTE' }),
        listarPrioridadesTurno(),
      ]);
      setTurnos(turnosData);
      setSedes(sedesData);
      setServicios(serviciosData);
      setCitasConfirmadas(citasData);
      setCitasPendientes(citasPendientesData);
      setPrioridades(prioridadesData);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function cargarTurnos(nextFilters = filtros) {
    const params = {
      ...(nextFilters.estado ? { estado: nextFilters.estado } : {}),
      ...(nextFilters.id_sede ? { id_sede: Number(nextFilters.id_sede) } : {}),
      ...(nextFilters.id_servicio ? { id_servicio: Number(nextFilters.id_servicio) } : {}),
    };
    const data = await listarTurnos(params);
    setTurnos(data);
  }

  async function cargarPantalla() {
    if (!filtros.id_sede || !filtros.id_servicio) return;

    try {
      const data = await obtenerPantallaCola({
        id_sede: Number(filtros.id_sede),
        id_servicio: Number(filtros.id_servicio),
      });
      setPantalla(data);
    } catch (error) {
      showError(error);
    }
  }

  function handleFiltroChange(event) {
    const { name, value } = event.target;
    setFiltros((prev) => ({ ...prev, [name]: value }));
  }

  function handleFormChange(event) {
    const { name, value } = event.target;
    if (name === 'id_cita') {
      const cita = citasConfirmadas.find((item) => item.id_cita === Number(value));
      setForm((prev) => ({
        ...prev,
        id_cita: value,
        id_paciente: cita ? String(cita.id_paciente) : '',
        id_sede: cita ? String(cita.id_sede) : '',
        id_servicio: cita ? String(cita.id_servicio) : '',
      }));
      return;
    }

    setForm((prev) => ({ ...prev, [name]: value }));
  }

  async function handleFiltrar(event) {
    event.preventDefault();
    setLoading(true);
    setMensaje(null);
    try {
      await cargarTurnos(filtros);
      await cargarPantalla();
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function handleGenerar(event) {
    event.preventDefault();
    setLoading(true);
    setMensaje(null);

    try {
      const payload = {
        numero_turno: buildTurnoNumber(),
        id_cita: Number(form.id_cita),
        id_paciente: Number(form.id_paciente),
        id_sede: Number(form.id_sede),
        id_servicio: Number(form.id_servicio),
        id_estacion: null,
        id_prioridad: Number(form.id_prioridad),
        idempotency_key: uuid(),
        ...(prioridadSeleccionada?.es_especial
          ? {
              autorizado_especial_por: usuarioActual?.id_usuario,
              motivo_especial: form.motivo_especial,
            }
          : {}),
      };

      const turno = await generarTurno(payload);
      const nextFilters = {
        ...filtros,
        id_sede: String(payload.id_sede),
        id_servicio: String(payload.id_servicio),
      };
      setFiltros(nextFilters);
      setForm(initialForm);
      await cargarTurnos(nextFilters);
      await refrescarCitasParaTurno();
      showSuccess(`Turno ${turno.numero_turno} generado correctamente.`);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function handleLlamarSiguiente() {
    if (!filtros.id_sede || !filtros.id_servicio) {
      setMensaje({ type: 'danger', text: 'Selecciona sede y servicio para llamar al siguiente paciente.' });
      return;
    }

    setLoading(true);
    setMensaje(null);
    try {
      const turno = await llamarSiguienteTurno({
        id_sede: Number(filtros.id_sede),
        id_servicio: Number(filtros.id_servicio),
        id_estacion: null,
      });
      await cargarTurnos(filtros);
      await cargarPantalla();
      showSuccess(`Turno ${turno.numero_turno} llamado.`);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  async function refrescarCitasParaTurno() {
    const [confirmadas, pendientes] = await Promise.all([
      listarCitas({ estado: 'CONFIRMADA' }),
      listarCitas({ estado: 'PENDIENTE' }),
    ]);
    setCitasConfirmadas(confirmadas);
    setCitasPendientes(pendientes);
  }

  async function cambiarEstadoTurno(turno, estadoFinal, notas) {
    setLoading(true);
    setMensaje(null);
    try {
      await finalizarTurno(turno.id_turno, { estado_final: estadoFinal, notas });
      await cargarTurnos(filtros);
      await cargarPantalla();
      showSuccess(`Turno ${turno.numero_turno} actualizado a ${estadoFinal}.`);
    } catch (error) {
      showError(error);
    } finally {
      setLoading(false);
    }
  }

  function abrirConsultaTurno(turno) {
    navigate(`/clinica?turno=${turno.id_turno}`);
  }

  function abrirPantallaEspera() {
    if (!filtros.id_sede || !filtros.id_servicio) {
      setMensaje({ type: 'danger', text: 'Primero selecciona sede y servicio para abrir la pantalla correcta.' });
      return;
    }

    window.open(
      `/pantalla-espera?sedeId=${filtros.id_sede}&servicioId=${filtros.id_servicio}`,
      '_blank',
      'noopener,noreferrer',
    );
  }

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Recepción</p>
          <h2>Sala de espera</h2>
          <p>Gestiona pacientes en cola, llama al siguiente y registra si se presenta a la atención.</p>
        </div>
        <div className="heading-icon">
          <i className="bi bi-ticket-perforated-fill" />
        </div>
      </div>

      <div className="row g-3 mb-4">
        <div className="col-12 col-md-4">
          <div className="stat-card">
            <i className="bi bi-ticket-perforated" />
            <span>Turnos encontrados</span>
            <strong>{stats.total}</strong>
          </div>
        </div>
        <div className="col-12 col-md-4">
          <div className="stat-card">
            <i className="bi bi-people" />
            <span>En espera</span>
            <strong>{stats.enCola}</strong>
          </div>
        </div>
        <div className="col-12 col-md-4">
          <div className="stat-card">
            <i className="bi bi-megaphone" />
            <span>Llamados</span>
            <strong>{stats.llamados}</strong>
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
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">
                  <i className="bi bi-ticket-detailed me-2" />
                  Registro manual de turno
                </h3>
                <p>Para citas confirmadas usa Ingreso. Este registro queda para casos especiales.</p>
              </div>
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={refrescarCitasParaTurno} disabled={loading}>
                <i className="bi bi-arrow-clockwise me-2" />
                Citas
              </button>
            </div>
            <form className="row g-3" onSubmit={handleGenerar}>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="id_cita">Cita confirmada</label>
                <select id="id_cita" name="id_cita" className="form-select rounded-4" value={form.id_cita} onChange={handleFormChange} required>
                  <option value="">
                    {citasDisponibles.length ? 'Selecciona cita confirmada' : 'No hay citas confirmadas disponibles'}
                  </option>
                  {citasDisponibles.map((cita) => (
                    <option key={cita.id_cita} value={cita.id_cita}>
                      {cita.paciente} - {cita.codigo_cita} - {cita.sede} / {cita.servicio}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="id_sede_turno">Sede</label>
                <select id="id_sede_turno" name="id_sede" className="form-select rounded-4" value={form.id_sede} onChange={handleFormChange} required disabled>
                  <option value="">Selecciona sede</option>
                  {sedes.map((sede) => (
                    <option key={sede.id_sede} value={sede.id_sede}>{sede.nombre}</option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="id_servicio_turno">Servicio</label>
                <select id="id_servicio_turno" name="id_servicio" className="form-select rounded-4" value={form.id_servicio} onChange={handleFormChange} required disabled>
                  <option value="">Selecciona servicio</option>
                  {servicios.map((servicio) => (
                    <option key={servicio.id_servicio} value={servicio.id_servicio}>{servicio.nombre}</option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="id_prioridad">Prioridad</label>
                <select id="id_prioridad" name="id_prioridad" className="form-select rounded-4" value={form.id_prioridad} onChange={handleFormChange} required>
                  <option value="">Selecciona prioridad</option>
                  {prioridades.map((prioridad) => (
                    <option key={prioridad.id_prioridad} value={prioridad.id_prioridad}>
                      {prioridad.nombre}
                    </option>
                  ))}
                </select>
              </div>
              {prioridadSeleccionada?.es_especial ? (
                <div className="col-12">
                  <label className="form-label fw-semibold" htmlFor="motivo_especial">Motivo especial</label>
                  <input id="motivo_especial" name="motivo_especial" className="form-control rounded-4" value={form.motivo_especial} onChange={handleFormChange} required />
                </div>
              ) : null}
              <div className="col-12">
                <button className="btn btn-primary rounded-pill fw-bold px-4 w-100" type="submit" disabled={loading}>
                  <i className="bi bi-plus-circle me-2" />
                  Registrar en sala de espera
                </button>
              </div>
            </form>
          </div>
        </div>

        <div className="col-12 col-xl-8">
          <div className="soft-card mb-4">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">
                  <i className="bi bi-broadcast me-2" />
                  Pantalla de espera
                </h3>
                <p>Turno actual y próximos pacientes del servicio seleccionado.</p>
              </div>
              <button className="btn btn-primary rounded-pill fw-bold" type="button" onClick={handleLlamarSiguiente} disabled={loading}>
                <i className="bi bi-megaphone me-2" />
                Llamar siguiente
              </button>
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={abrirPantallaEspera}>
                <i className="bi bi-display me-2" />
                Abrir pantalla
              </button>
            </div>

            <form className="filters-bar mb-4" onSubmit={handleFiltrar}>
              <div>
                <label className="form-label" htmlFor="filtro_sede_turno">Sede</label>
                <select id="filtro_sede_turno" name="id_sede" className="form-select rounded-pill" value={filtros.id_sede} onChange={handleFiltroChange}>
                  <option value="">Selecciona sede</option>
                  {sedes.map((sede) => (
                    <option key={sede.id_sede} value={sede.id_sede}>{sede.nombre}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className="form-label" htmlFor="filtro_servicio_turno">Servicio</label>
                <select id="filtro_servicio_turno" name="id_servicio" className="form-select rounded-pill" value={filtros.id_servicio} onChange={handleFiltroChange}>
                  <option value="">Selecciona servicio</option>
                  {servicios.map((servicio) => (
                    <option key={servicio.id_servicio} value={servicio.id_servicio}>{servicio.nombre}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className="form-label" htmlFor="filtro_estado_turno">Estado</label>
                <select id="filtro_estado_turno" name="estado" className="form-select rounded-pill" value={filtros.estado} onChange={handleFiltroChange}>
                  <option value="">Todos</option>
                  {estadosTurno.map((estado) => (
                    <option key={estado} value={estado}>{estado}</option>
                  ))}
                </select>
              </div>
              <div className="filters-actions">
                <button className="btn btn-primary rounded-pill fw-bold" type="submit" disabled={loading}>
                  <i className="bi bi-search me-2" />
                  Filtrar
                </button>
              </div>
            </form>

            <div className="queue-screen">
              <div className="queue-current">
                <span>Turno actual</span>
                <TurnoActualNumero value={pantalla.actual?.numero_turno} />
                <p>{pantalla.actual ? `${pantalla.actual.prioridad} · ${pantalla.actual.servicio}` : 'Sin turno llamado'}</p>
              </div>
              <div className="queue-next">
                <span>Próximos</span>
                {pantalla.proximos.length ? (
                  pantalla.proximos.map((turno) => (
                    <div key={turno.id_turno}>
                      <strong>{turno.numero_turno}</strong>
                      <small>{turno.prioridad}</small>
                    </div>
                  ))
                ) : (
                  <p>Sin turnos pendientes</p>
                )}
              </div>
            </div>
          </div>

          <div className="soft-card">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1">
                  <i className="bi bi-list-check me-2" />
                  Pacientes en espera
                </h3>
                <p>{loading ? 'Cargando información...' : `${turnos.length} turno(s) encontrados`}</p>
              </div>
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={() => cargarDatosIniciales()} disabled={loading}>
                <i className="bi bi-arrow-clockwise me-2" />
                Actualizar
              </button>
            </div>

            {turnos.length ? (
              <div className="appointment-list">
                {turnos.map((turno) => (
                  <TurnoCard
                    key={turno.id_turno}
                    turno={turno}
                    onAbrirConsulta={abrirConsultaTurno}
                    onCancelar={(item) => cambiarEstadoTurno(item, 'CANCELADO', 'Cancelación operativa')}
                    onFinalizar={(item) => cambiarEstadoTurno(item, 'FINALIZADO', 'Atención finalizada')}
                    onNoShow={(item) => cambiarEstadoTurno(item, 'NO_SHOW', 'Paciente no se presentó')}
                  />
                ))}
              </div>
            ) : (
              <div className="empty-state">
                <i className="bi bi-ticket-perforated" />
                <h3>No hay pacientes en espera</h3>
                <p>Cuando se genere un turno aparecerá en esta sección.</p>
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
