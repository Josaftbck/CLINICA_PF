import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';

import { listarCitas } from '../../citas/services/citasService.js';
import { generarTurno, listarPrioridadesTurno, listarTurnos } from '../../turnos/services/turnosService.js';
import { getTurnoErrorMessage } from '../../turnos/utils/errorMessages.js';
import { useAuth } from '../../../context/AuthContext.jsx';

const initialForm = {
  id_cita: '',
  id_prioridad: '',
  motivo_especial: '',
};

function normalizeSearch(value) {
  return String(value || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim();
}

function buildTurnoNumber() {
  return `T-${Date.now()}`;
}

function uuid() {
  if (window.crypto?.randomUUID) {
    return window.crypto.randomUUID();
  }
  return `00000000-0000-4000-8000-${String(Date.now()).padStart(12, '0').slice(-12)}`;
}

function formatDate(value) {
  return value ? new Date(value).toLocaleString() : 'Sin horario';
}

export function IngresoPage() {
  const { usuarioActual } = useAuth();
  const [citasConfirmadas, setCitasConfirmadas] = useState([]);
  const [turnos, setTurnos] = useState([]);
  const [prioridades, setPrioridades] = useState([]);
  const [form, setForm] = useState(initialForm);
  const [query, setQuery] = useState('');
  const [mensaje, setMensaje] = useState(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    cargarDatos();
  }, []);

  const citasConTurnoActivo = useMemo(
    () =>
      new Set(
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

  const queryTokens = normalizeSearch(query).split(/\s+/).filter(Boolean);
  const citasFiltradas = useMemo(
    () =>
      citasDisponibles.filter((cita) => {
        if (!queryTokens.length) return true;
        const text = normalizeSearch(`${cita.paciente || ''} ${cita.codigo_cita || ''} ${cita.servicio || ''} ${cita.sede || ''}`);
        return queryTokens.every((token) => text.includes(token));
      }),
    [citasDisponibles, queryTokens],
  );

  const citaSeleccionada = citasDisponibles.find((cita) => cita.id_cita === Number(form.id_cita));
  const prioridadSeleccionada = prioridades.find((prioridad) => prioridad.id_prioridad === Number(form.id_prioridad));

  async function cargarDatos() {
    setLoading(true);
    try {
      const [citasData, turnosData, prioridadesData] = await Promise.all([
        listarCitas({ estado: 'CONFIRMADA' }),
        listarTurnos(),
        listarPrioridadesTurno(),
      ]);
      setCitasConfirmadas(citasData);
      setTurnos(turnosData);
      setPrioridades(prioridadesData);
      if (!form.id_prioridad && prioridadesData.length) {
        const normal = prioridadesData.find((prioridad) => !prioridad.es_especial) || prioridadesData[0];
        setForm((current) => ({ ...current, id_prioridad: String(normal.id_prioridad) }));
      }
    } catch (error) {
      setMensaje({ type: 'danger', text: getTurnoErrorMessage(error) });
    } finally {
      setLoading(false);
    }
  }

  function seleccionarCita(cita) {
    setForm((current) => ({ ...current, id_cita: String(cita.id_cita) }));
    setMensaje(null);
  }

  async function registrarLlegada(event) {
    event.preventDefault();
    if (!citaSeleccionada) {
      setMensaje({ type: 'danger', text: 'Selecciona la cita del paciente que llegó.' });
      return;
    }
    if (!form.id_prioridad) {
      setMensaje({ type: 'danger', text: 'Selecciona la prioridad de atención.' });
      return;
    }

    setLoading(true);
    setMensaje(null);
    try {
      const payload = {
        numero_turno: buildTurnoNumber(),
        id_cita: citaSeleccionada.id_cita,
        id_paciente: citaSeleccionada.id_paciente,
        id_sede: citaSeleccionada.id_sede,
        id_servicio: citaSeleccionada.id_servicio,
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
      await cargarDatos();
      setForm((current) => ({ ...current, id_cita: '', motivo_especial: '' }));
      setMensaje({ type: 'success', text: `Llegada registrada. Turno ${turno.numero_turno} enviado a sala de espera.` });
    } catch (error) {
      setMensaje({ type: 'danger', text: getTurnoErrorMessage(error) });
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Ingreso</p>
          <h2>Registrar llegada</h2>
          <p>Busca la cita confirmada del paciente y registra su ingreso a sala de espera.</p>
        </div>
        <Link className="btn btn-light rounded-pill fw-semibold" to="/sala-espera">
          <i className="bi bi-people me-2" />
          Ver sala de espera
        </Link>
      </div>

      {mensaje ? (
        <div className={`alert alert-${mensaje.type} rounded-4`}>
          <i className={`bi ${mensaje.type === 'success' ? 'bi-check-circle' : 'bi-exclamation-triangle'} me-2`} />
          {mensaje.text}
        </div>
      ) : null}

      <div className="ingreso-workspace">
        <section className="soft-card ingreso-search-panel">
          <div className="section-header">
            <div>
              <h3 className="card-title mb-1">Citas confirmadas</h3>
              <p>{citasFiltradas.length} paciente(s) pendiente(s) de ingreso.</p>
            </div>
            <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={cargarDatos} disabled={loading}>
              <i className="bi bi-arrow-clockwise me-2" />
              Actualizar
            </button>
          </div>

          <div className="patient-search-box mb-3">
            <i className="bi bi-search" />
            <input
              type="search"
              placeholder="Nombre, apellido, código de cita o servicio"
              value={query}
              onChange={(event) => setQuery(event.target.value)}
            />
          </div>

          <div className="ingreso-list">
            {citasFiltradas.length ? (
              citasFiltradas.map((cita) => (
                <button
                  key={cita.id_cita}
                  className={`ingreso-cita-card ${citaSeleccionada?.id_cita === cita.id_cita ? 'active' : ''}`}
                  type="button"
                  onClick={() => seleccionarCita(cita)}
                >
                  <span>
                    <i className="bi bi-person-vcard" />
                  </span>
                  <div>
                    <strong>{cita.paciente || `Paciente ${cita.id_paciente}`}</strong>
                    <small>{cita.codigo_cita} · {cita.servicio}</small>
                    <small>{formatDate(cita.inicio_slot)}</small>
                  </div>
                </button>
              ))
            ) : (
              <div className="empty-state">
                <i className="bi bi-calendar-check" />
                <h3>No hay citas confirmadas para ingreso</h3>
                <p>Confirma la cita en Agenda antes de registrar la llegada.</p>
              </div>
            )}
          </div>
        </section>

        <aside className="soft-card ingreso-register-panel">
          <p className="section-label">Registro de ingreso</p>
          <h3 className="card-title">Enviar paciente a sala de espera</h3>

          {citaSeleccionada ? (
            <div className="selected-arrival-card">
              <strong>{citaSeleccionada.paciente}</strong>
              <span>{citaSeleccionada.sede}</span>
              <span>{citaSeleccionada.servicio}</span>
              <span>{formatDate(citaSeleccionada.inicio_slot)}</span>
            </div>
          ) : (
            <p className="arrival-help">Selecciona la cita del paciente que se presentó en recepción.</p>
          )}

          <form className="arrival-form" onSubmit={registrarLlegada}>
            <label className="form-label fw-semibold" htmlFor="id_prioridad_ingreso">Prioridad de atención</label>
            <select
              id="id_prioridad_ingreso"
              name="id_prioridad"
              className="form-select rounded-4"
              value={form.id_prioridad}
              onChange={(event) => setForm((current) => ({ ...current, id_prioridad: event.target.value }))}
              required
            >
              <option value="">Selecciona prioridad</option>
              {prioridades.map((prioridad) => (
                <option key={prioridad.id_prioridad} value={prioridad.id_prioridad}>
                  {prioridad.nombre}
                </option>
              ))}
            </select>

            {prioridadSeleccionada?.es_especial ? (
              <>
                <label className="form-label fw-semibold" htmlFor="motivo_especial_ingreso">Motivo especial</label>
                <input
                  id="motivo_especial_ingreso"
                  className="form-control rounded-4"
                  value={form.motivo_especial}
                  onChange={(event) => setForm((current) => ({ ...current, motivo_especial: event.target.value }))}
                  required
                />
              </>
            ) : null}

            <button className="btn btn-primary rounded-pill fw-bold w-100" type="submit" disabled={loading || !citaSeleccionada}>
              <i className="bi bi-person-check me-2" />
              Registrar llegada
            </button>
          </form>
        </aside>
      </div>
    </div>
  );
}
