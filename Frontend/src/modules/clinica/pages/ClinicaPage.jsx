import { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';

import { listarTurnos } from '../../turnos/services/turnosService.js';
import {
  abrirConsulta,
  agregarCorreccion,
  agregarDetalleReceta,
  agregarDiagnostico,
  agregarSignosVitales,
  cambiarEstadoOrden,
  cerrarConsulta,
  crearOrden,
  crearReceta,
  listarAuditoria,
  listarDiagnosticos,
  listarMedicamentos,
  listarMedicos,
  listarTiposOrden,
} from '../services/clinicaService.js';

const initialConsulta = {
  id_turno: '',
  id_medico: '',
  motivo_consulta: 'Dolor abdominal y acidez',
  hallazgos_clinicos: 'Paciente estable, dolor leve a la palpación.',
  evaluacion: 'Cuadro compatible con gastritis.',
  plan_tratamiento: 'Tratamiento sintomático y control.',
};

const initialSignos = {
  temperatura: '36.8',
  frecuencia_cardiaca: '78',
  frecuencia_respiratoria: '16',
  presion_sistolica: '118',
  presion_diastolica: '76',
  saturacion_oxigeno: '98',
  peso_kg: '68.5',
  talla_m: '1.64',
};

const initialDiagnostico = {
  id_diagnostico: '',
  tipo_diagnostico: 'PRINCIPAL',
  notas: 'Diagnóstico principal de la atención.',
};

const initialReceta = {
  id_medicamento: '',
  dosis: '500 mg',
  frecuencia: 'Cada 8 horas',
  duracion_dias: '5',
  via_administracion: 'Oral',
  notas: '',
  justificacion_duplicidad: '',
};

const initialOrden = {
  id_tipo_orden: '',
  notas: 'Orden solicitada desde consulta clínica.',
  nombre_estudio: 'Hemograma completo',
  descripcion: 'Biometría hemática completa.',
};

const errorMessages = {
  TURNO_NO_VALIDO_PARA_CONSULTA: 'El turno debe estar llamado o en atención para abrir consulta.',
  CONSULTA_ABIERTA_EXISTENTE: 'Ese turno ya tiene una consulta abierta.',
  CONSULTA_SIN_DIAGNOSTICO: 'Agrega al menos un diagnóstico antes de cerrar.',
  CONSULTA_CERRADA_INMUTABLE: 'La consulta ya está cerrada; solo acepta correcciones.',
  CONSULTA_NO_CERRADA: 'La receta u orden requiere una consulta cerrada.',
  ALERGIA_MEDICAMENTO: 'El paciente tiene alergia al medicamento o principio activo.',
  PRINCIPIO_ACTIVO_DUPLICADO: 'Ya existe ese principio activo; agrega justificación para duplicarlo.',
  ORDEN_NO_EXISTE: 'La orden indicada no existe.',
  ESTADO_ORDEN_INVALIDO: 'El estado de la orden no es válido.',
};

function showErrorText(error) {
  const detail = error.response?.data?.detail;
  return errorMessages[detail] || detail || 'No se pudo completar la operación.';
}

function numberOrNull(value) {
  return value === '' || value === null || value === undefined ? null : Number(value);
}

function turnoTimestamp(turno) {
  return new Date(turno.llamado_en || turno.en_atencion_en || turno.emitido_en || 0).getTime();
}

export function ClinicaPage() {
  const [searchParams] = useSearchParams();
  const turnoParam = searchParams.get('turno');
  const [turnos, setTurnos] = useState([]);
  const [medicos, setMedicos] = useState([]);
  const [diagnosticos, setDiagnosticos] = useState([]);
  const [medicamentos, setMedicamentos] = useState([]);
  const [tiposOrden, setTiposOrden] = useState([]);
  const [consultaForm, setConsultaForm] = useState(initialConsulta);
  const [signosForm, setSignosForm] = useState(initialSignos);
  const [diagnosticoForm, setDiagnosticoForm] = useState(initialDiagnostico);
  const [recetaForm, setRecetaForm] = useState(initialReceta);
  const [ordenForm, setOrdenForm] = useState(initialOrden);
  const [consulta, setConsulta] = useState(null);
  const [receta, setReceta] = useState(null);
  const [orden, setOrden] = useState(null);
  const [auditoria, setAuditoria] = useState([]);
  const [mensaje, setMensaje] = useState(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    cargarInicial();
  }, []);

  const turnosValidos = useMemo(
    () => turnos
      .filter((turno) => ['LLAMADO', 'EN_ATENCION'].includes(turno.estado))
      .sort((a, b) => turnoTimestamp(b) - turnoTimestamp(a)),
    [turnos],
  );

  async function cargarInicial() {
    setLoading(true);
    try {
      const [turnosLlamadosData, turnosAtencionData, medicosData, diagnosticosData, medicamentosData, tiposData] = await Promise.all([
        listarTurnos({ estado: 'LLAMADO' }),
        listarTurnos({ estado: 'EN_ATENCION' }),
        listarMedicos(),
        listarDiagnosticos(),
        listarMedicamentos(),
        listarTiposOrden(),
      ]);
      const turnosData = [...turnosLlamadosData, ...turnosAtencionData]
        .sort((a, b) => turnoTimestamp(b) - turnoTimestamp(a));
      setTurnos(turnosData);
      setMedicos(medicosData);
      setDiagnosticos(diagnosticosData);
      setMedicamentos(medicamentosData);
      setTiposOrden(tiposData);
      setConsultaForm((current) => ({
        ...current,
        id_turno: turnoParam || current.id_turno || String(turnosData.find((t) => ['LLAMADO', 'EN_ATENCION'].includes(t.estado))?.id_turno || ''),
        id_medico: current.id_medico || String(medicosData[0]?.id_medico || ''),
      }));
      setDiagnosticoForm((current) => ({ ...current, id_diagnostico: current.id_diagnostico || String(diagnosticosData[0]?.id_diagnostico || '') }));
      setRecetaForm((current) => ({ ...current, id_medicamento: current.id_medicamento || String(medicamentosData[0]?.id_medicamento || '') }));
      setOrdenForm((current) => ({ ...current, id_tipo_orden: current.id_tipo_orden || String(tiposData[0]?.id_tipo_orden || '') }));
    } catch (error) {
      setMensaje({ type: 'danger', text: showErrorText(error) });
    } finally {
      setLoading(false);
    }
  }

  function update(setter) {
    return (event) => {
      const { name, value } = event.target;
      setter((current) => ({ ...current, [name]: value }));
    };
  }

  async function runAction(action, success) {
    setLoading(true);
    setMensaje(null);
    try {
      const result = await action();
      setMensaje({ type: 'success', text: success });
      return result;
    } catch (error) {
      setMensaje({ type: 'danger', text: showErrorText(error) });
      return null;
    } finally {
      setLoading(false);
    }
  }

  async function handleAbrirConsulta(event) {
    event.preventDefault();
    const result = await runAction(
      () => abrirConsulta({
        ...consultaForm,
        id_turno: Number(consultaForm.id_turno),
        id_medico: Number(consultaForm.id_medico),
      }),
      'Consulta abierta correctamente.',
    );
    if (result) setConsulta(result);
  }

  async function handleSignos(event) {
    event.preventDefault();
    if (!consulta) return;
    await runAction(
      () => agregarSignosVitales(consulta.id_consulta, {
        temperatura: numberOrNull(signosForm.temperatura),
        frecuencia_cardiaca: numberOrNull(signosForm.frecuencia_cardiaca),
        frecuencia_respiratoria: numberOrNull(signosForm.frecuencia_respiratoria),
        presion_sistolica: numberOrNull(signosForm.presion_sistolica),
        presion_diastolica: numberOrNull(signosForm.presion_diastolica),
        saturacion_oxigeno: numberOrNull(signosForm.saturacion_oxigeno),
        peso_kg: numberOrNull(signosForm.peso_kg),
        talla_m: numberOrNull(signosForm.talla_m),
      }),
      'Signos vitales registrados.',
    );
  }

  async function handleDiagnostico(event) {
    event.preventDefault();
    if (!consulta) return;
    await runAction(
      () => agregarDiagnostico(consulta.id_consulta, {
        id_diagnostico: Number(diagnosticoForm.id_diagnostico),
        tipo_diagnostico: diagnosticoForm.tipo_diagnostico,
        notas: diagnosticoForm.notas || null,
      }),
      'Diagnóstico agregado.',
    );
  }

  async function handleCerrar() {
    if (!consulta) return;
    const result = await runAction(() => cerrarConsulta(consulta.id_consulta), 'Consulta cerrada y bloqueada.');
    if (result) setConsulta(result);
  }

  async function handleCorreccion() {
    if (!consulta) return;
    await runAction(
      async () => {
        const result = await agregarCorreccion(consulta.id_consulta, {
          nota_correccion: 'Corrección registrada desde la consulta clínica.',
          motivo: 'Ajuste de nota posterior al cierre',
        });
        const audit = await listarAuditoria({ nombre_entidad: 'cli.CorreccionesConsulta' });
        setAuditoria(audit);
        return result;
      },
      'Corrección registrada con auditoría.',
    );
  }

  async function handleCrearReceta() {
    if (!consulta) return;
    const result = await runAction(() => crearReceta({ id_consulta: consulta.id_consulta }), 'Receta creada.');
    if (result) setReceta(result);
  }

  async function handleDetalleReceta(event) {
    event.preventDefault();
    if (!receta) return;
    await runAction(
      async () => {
        const result = await agregarDetalleReceta(receta.id_receta, {
          id_medicamento: Number(recetaForm.id_medicamento),
          dosis: recetaForm.dosis,
          frecuencia: recetaForm.frecuencia,
          duracion_dias: Number(recetaForm.duracion_dias),
          via_administracion: recetaForm.via_administracion || null,
          notas: recetaForm.notas || null,
          justificacion_duplicidad: recetaForm.justificacion_duplicidad || null,
        });
        const audit = await listarAuditoria({ nombre_entidad: 'rec.DetalleReceta' });
        setAuditoria(audit);
        return result;
      },
      'Detalle de receta agregado.',
    );
  }

  async function handleCrearOrden(event) {
    event.preventDefault();
    if (!consulta) return;
    const result = await runAction(
      () => crearOrden({
        id_consulta: consulta.id_consulta,
        id_tipo_orden: Number(ordenForm.id_tipo_orden),
        notas: ordenForm.notas || null,
        detalles: [{ nombre_estudio: ordenForm.nombre_estudio, descripcion: ordenForm.descripcion || null }],
      }),
      'Orden médica creada.',
    );
    if (result) setOrden(result);
  }

  async function handleCambiarOrden(nuevoEstado) {
    if (!orden) return;
    const result = await runAction(
      async () => {
        const updated = await cambiarEstadoOrden(orden.id_orden, {
          nuevo_estado: nuevoEstado,
          notas: `Cambio a ${nuevoEstado} desde consulta clínica`,
        });
        const audit = await listarAuditoria({ nombre_entidad: 'ord.OrdenesMedicas' });
        setAuditoria(audit);
        return updated;
      },
      `Orden actualizada a ${nuevoEstado}.`,
    );
    if (result) setOrden(result);
  }

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Atención médica</p>
          <h2>Consulta clínica</h2>
          <p>Registra la atención del paciente, diagnóstico, receta y órdenes médicas.</p>
        </div>
        <div className="heading-icon">
          <i className="bi bi-clipboard2-pulse-fill" />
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
              <h3 className="card-title mb-0"><i className="bi bi-door-open me-2" />Abrir consulta</h3>
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={cargarInicial} disabled={loading}>
                <i className="bi bi-arrow-clockwise me-2" />Actualizar
              </button>
            </div>
            <form className="row g-3" onSubmit={handleAbrirConsulta}>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="id_turno">Turno llamado</label>
                <select id="id_turno" name="id_turno" className="form-select rounded-4" value={consultaForm.id_turno} onChange={update(setConsultaForm)} required>
                  <option value="">Selecciona turno</option>
                  {turnosValidos.map((turno) => (
                    <option key={turno.id_turno} value={turno.id_turno}>
                      {turno.numero_turno} - {turno.paciente}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="id_medico">Médico</label>
                <select id="id_medico" name="id_medico" className="form-select rounded-4" value={consultaForm.id_medico} onChange={update(setConsultaForm)} required>
                  <option value="">Selecciona médico</option>
                  {medicos.map((medico) => (
                    <option key={medico.id_medico} value={medico.id_medico}>{medico.nombre}</option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <label className="form-label fw-semibold" htmlFor="motivo_consulta">Motivo</label>
                <textarea id="motivo_consulta" name="motivo_consulta" className="form-control rounded-4" rows="2" value={consultaForm.motivo_consulta} onChange={update(setConsultaForm)} />
              </div>
              <div className="col-12">
                <button className="btn btn-primary rounded-pill fw-bold w-100" type="submit" disabled={loading}>
                  <i className="bi bi-play-circle me-2" />Abrir consulta
                </button>
              </div>
            </form>
          </div>
        </div>

        <div className="col-12 col-xl-8">
          <div className="soft-card mb-4">
            <div className="section-header">
              <div>
                <h3 className="card-title mb-1"><i className="bi bi-file-medical me-2" />Consulta activa</h3>
                <p>{consulta ? `Consulta ${consulta.id_consulta} - ${consulta.estado}` : 'Abre una consulta desde un turno llamado.'}</p>
              </div>
              <button className="btn btn-primary rounded-pill fw-bold" type="button" onClick={handleCerrar} disabled={!consulta || consulta.estado === 'CERRADA' || loading}>
                <i className="bi bi-lock-fill me-2" />Cerrar
              </button>
            </div>

            <div className="clinical-grid">
              <form className="clinical-panel" onSubmit={handleSignos}>
                <h4>Signos vitales</h4>
                <div className="clinical-fields">
                  <input name="temperatura" className="form-control rounded-pill" placeholder="Temp." value={signosForm.temperatura} onChange={update(setSignosForm)} />
                  <input name="frecuencia_cardiaca" className="form-control rounded-pill" placeholder="FC" value={signosForm.frecuencia_cardiaca} onChange={update(setSignosForm)} />
                  <input name="presion_sistolica" className="form-control rounded-pill" placeholder="PS" value={signosForm.presion_sistolica} onChange={update(setSignosForm)} />
                  <input name="presion_diastolica" className="form-control rounded-pill" placeholder="PD" value={signosForm.presion_diastolica} onChange={update(setSignosForm)} />
                </div>
                <button className="btn btn-light rounded-pill fw-semibold" type="submit" disabled={!consulta || consulta.estado === 'CERRADA' || loading}>Guardar signos</button>
              </form>

              <form className="clinical-panel" onSubmit={handleDiagnostico}>
                <h4>Diagnóstico</h4>
                <select name="id_diagnostico" className="form-select rounded-pill" value={diagnosticoForm.id_diagnostico} onChange={update(setDiagnosticoForm)}>
                  {diagnosticos.map((dx) => <option key={dx.id_diagnostico} value={dx.id_diagnostico}>{dx.codigo} - {dx.nombre}</option>)}
                </select>
                <input name="notas" className="form-control rounded-pill" value={diagnosticoForm.notas} onChange={update(setDiagnosticoForm)} />
                <button className="btn btn-light rounded-pill fw-semibold" type="submit" disabled={!consulta || consulta.estado === 'CERRADA' || loading}>Agregar diagnóstico</button>
              </form>
            </div>

            <button className="btn btn-outline-primary rounded-pill fw-semibold mt-3" type="button" onClick={handleCorreccion} disabled={!consulta || loading}>
              <i className="bi bi-pencil-square me-2" />Agregar corrección
            </button>
          </div>

          <div className="clinical-grid mb-4">
            <div className="soft-card">
              <div className="section-header">
                <div>
                  <h3 className="card-title mb-1"><i className="bi bi-capsule-pill me-2" />Receta</h3>
                  <p>{receta ? `Receta ${receta.id_receta}` : 'Cierra la consulta para crear la receta.'}</p>
                </div>
                <button className="btn btn-primary rounded-pill fw-bold" type="button" onClick={handleCrearReceta} disabled={!consulta || consulta.estado !== 'CERRADA' || receta || loading}>Crear</button>
              </div>
              <form className="row g-3" onSubmit={handleDetalleReceta}>
                <div className="col-12">
                  <select name="id_medicamento" className="form-select rounded-pill" value={recetaForm.id_medicamento} onChange={update(setRecetaForm)}>
                    {medicamentos.map((m) => <option key={m.id_medicamento} value={m.id_medicamento}>{m.nombre} - {m.principio_activo}</option>)}
                  </select>
                </div>
                <div className="col-6"><input name="dosis" className="form-control rounded-pill" value={recetaForm.dosis} onChange={update(setRecetaForm)} /></div>
                <div className="col-6"><input name="frecuencia" className="form-control rounded-pill" value={recetaForm.frecuencia} onChange={update(setRecetaForm)} /></div>
                <div className="col-12"><input name="justificacion_duplicidad" className="form-control rounded-pill" placeholder="Motivo si repites un medicamento similar" value={recetaForm.justificacion_duplicidad} onChange={update(setRecetaForm)} /></div>
                <div className="col-12"><button className="btn btn-light rounded-pill fw-semibold" type="submit" disabled={!receta || loading}>Agregar medicamento</button></div>
              </form>
            </div>

            <div className="soft-card">
              <div className="section-header">
                <div>
                  <h3 className="card-title mb-1"><i className="bi bi-clipboard2-check me-2" />Orden médica</h3>
                  <p>{orden ? `Orden ${orden.id_orden} - ${orden.estado}` : 'Laboratorio, imagen u otro estudio.'}</p>
                </div>
              </div>
              <form className="row g-3" onSubmit={handleCrearOrden}>
                <div className="col-12">
                  <select name="id_tipo_orden" className="form-select rounded-pill" value={ordenForm.id_tipo_orden} onChange={update(setOrdenForm)}>
                    {tiposOrden.map((tipo) => <option key={tipo.id_tipo_orden} value={tipo.id_tipo_orden}>{tipo.nombre}</option>)}
                  </select>
                </div>
                <div className="col-12"><input name="nombre_estudio" className="form-control rounded-pill" value={ordenForm.nombre_estudio} onChange={update(setOrdenForm)} /></div>
                <div className="col-12"><button className="btn btn-primary rounded-pill fw-bold" type="submit" disabled={!consulta || consulta.estado !== 'CERRADA' || loading}>Crear orden</button></div>
              </form>
              <div className="clinical-actions">
                {['EN_PROCESO', 'COMPLETADA', 'ENTREGADA'].map((estado) => (
                  <button key={estado} className="btn btn-sm btn-light rounded-pill fw-semibold" type="button" onClick={() => handleCambiarOrden(estado)} disabled={!orden || loading}>{estado}</button>
                ))}
              </div>
            </div>
          </div>

          <div className="soft-card">
            <h3 className="card-title"><i className="bi bi-shield-check me-2" />Cambios recientes</h3>
            {auditoria.length ? (
              <div className="appointment-list">
                {auditoria.slice(0, 4).map((item) => (
                  <article className="appointment-card" key={item.id_auditoria}>
                    <div>
                      <h3>{item.accion}</h3>
                      <p className="appointment-code">{item.nombre_entidad} #{item.id_entidad}</p>
                      <p>{item.motivo || 'Sin motivo registrado'}</p>
                    </div>
                  </article>
                ))}
              </div>
            ) : (
              <p className="text-muted mb-0">Las correcciones y cambios de órdenes aparecerán aquí.</p>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
