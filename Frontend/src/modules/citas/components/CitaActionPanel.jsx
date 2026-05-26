import { useEffect, useState } from 'react';

export function CitaActionPanel({
  action,
  cita,
  loading,
  onClose,
  onConfirmCancel,
  onConfirmConfirm,
  onConfirmReprogram,
  onLoadSlots,
  sedes,
  servicios,
  slots,
}) {
  const [motivo, setMotivo] = useState('');
  const [notas, setNotas] = useState('');
  const [reprogramacion, setReprogramacion] = useState({
    codigo_cita: '',
    id_sede: '',
    id_servicio: '',
    id_slot: '',
    motivo: '',
  });
  const [errores, setErrores] = useState({});

  useEffect(() => {
    setMotivo('');
    setNotas('');
    setErrores({});
    setReprogramacion({
      codigo_cita: cita ? `${cita.codigo_cita}-R` : '',
      id_sede: cita?.id_sede ? String(cita.id_sede) : '',
      id_servicio: cita?.id_servicio ? String(cita.id_servicio) : '',
      id_slot: '',
      motivo: '',
    });

    if (cita?.id_sede && cita?.id_servicio) {
      onLoadSlots(cita.id_sede, cita.id_servicio);
    }
  }, [action, cita]);

  if (!action || !cita) return null;

  function handleReprogramChange(event) {
    const { name, value } = event.target;
    setReprogramacion((current) => {
      const next = { ...current, [name]: value };
      if (name === 'id_sede' || name === 'id_servicio') {
        next.id_slot = '';
        const sede = name === 'id_sede' ? value : next.id_sede;
        const servicio = name === 'id_servicio' ? value : next.id_servicio;
        onLoadSlots(sede ? Number(sede) : null, servicio ? Number(servicio) : null);
      }
      return next;
    });
    setErrores((current) => ({ ...current, [name]: '' }));
  }

  function submitCancel() {
    if (!motivo.trim()) {
      setErrores({ motivo: 'Ingresa el motivo de cancelación.' });
      return;
    }
    onConfirmCancel(cita.id_cita, { motivo: motivo.trim() });
  }

  function submitReprogram() {
    const next = {};
    if (!reprogramacion.codigo_cita.trim()) next.codigo_cita = 'Ingresa el nuevo código.';
    if (!reprogramacion.id_slot) next.id_slot = 'Selecciona un nuevo horario.';
    if (Object.keys(next).length) {
      setErrores(next);
      return;
    }

    onConfirmReprogram(cita.id_cita, {
      codigo_cita: reprogramacion.codigo_cita.trim(),
      id_sede: reprogramacion.id_sede ? Number(reprogramacion.id_sede) : null,
      id_servicio: reprogramacion.id_servicio ? Number(reprogramacion.id_servicio) : null,
      id_slot: Number(reprogramacion.id_slot),
      motivo: reprogramacion.motivo || null,
      canal: 'WEB',
    });
  }

  return (
    <div className="action-panel">
      <div className="action-panel-header">
        <div>
          <p className="section-label">Acción de cita</p>
          <h3>{action === 'confirmar' ? 'Confirmar cita con el paciente' : action === 'cancelar' ? 'Cancelar cita' : 'Reprogramar cita'}</h3>
          <span>{cita.codigo_cita} - {cita.paciente}</span>
        </div>
        <button className="btn btn-light rounded-circle" type="button" onClick={onClose}>
          <i className="bi bi-x-lg" />
        </button>
      </div>

      {action === 'confirmar' ? (
        <div className="vstack gap-3">
          <label className="form-label fw-semibold" htmlFor="notas_confirmar">Notas opcionales</label>
          <input id="notas_confirmar" className="form-control rounded-4" value={notas} onChange={(event) => setNotas(event.target.value)} />
          <button className="btn btn-primary rounded-pill fw-bold" type="button" disabled={loading} onClick={() => onConfirmConfirm(cita.id_cita, { notas: notas || null })}>
            Confirmar cita
          </button>
        </div>
      ) : null}

      {action === 'cancelar' ? (
        <div className="vstack gap-3">
          <label className="form-label fw-semibold" htmlFor="motivo_cancelar">Motivo de cancelación</label>
          <textarea
            id="motivo_cancelar"
            className={`form-control rounded-4 ${errores.motivo ? 'is-invalid' : ''}`}
            rows="3"
            value={motivo}
            onChange={(event) => {
              setMotivo(event.target.value);
              setErrores({});
            }}
          />
          {errores.motivo ? <div className="invalid-feedback d-block">{errores.motivo}</div> : null}
          <button className="btn btn-danger rounded-pill fw-bold" type="button" disabled={loading} onClick={submitCancel}>
            Cancelar cita
          </button>
        </div>
      ) : null}

      {action === 'reprogramar' ? (
        <div className="row g-3">
          <div className="col-12">
            <label className="form-label fw-semibold" htmlFor="nuevo_codigo">Nuevo código</label>
            <input id="nuevo_codigo" name="codigo_cita" className={`form-control rounded-4 ${errores.codigo_cita ? 'is-invalid' : ''}`} value={reprogramacion.codigo_cita} onChange={handleReprogramChange} />
            {errores.codigo_cita ? <div className="invalid-feedback">{errores.codigo_cita}</div> : null}
          </div>
          <div className="col-12 col-md-6">
            <label className="form-label fw-semibold" htmlFor="reprogramar_sede">Sede</label>
            <select id="reprogramar_sede" name="id_sede" className="form-select rounded-4" value={reprogramacion.id_sede} onChange={handleReprogramChange}>
              <option value="">Mantener sede</option>
              {sedes.map((sede) => <option key={sede.id_sede} value={sede.id_sede}>{sede.nombre}</option>)}
            </select>
          </div>
          <div className="col-12 col-md-6">
            <label className="form-label fw-semibold" htmlFor="reprogramar_servicio">Servicio</label>
            <select id="reprogramar_servicio" name="id_servicio" className="form-select rounded-4" value={reprogramacion.id_servicio} onChange={handleReprogramChange}>
              <option value="">Mantener servicio</option>
              {servicios.map((servicio) => <option key={servicio.id_servicio} value={servicio.id_servicio}>{servicio.nombre}</option>)}
            </select>
          </div>
          <div className="col-12">
            <label className="form-label fw-semibold" htmlFor="reprogramar_slot">Nuevo horario</label>
            <select id="reprogramar_slot" name="id_slot" className={`form-select rounded-4 ${errores.id_slot ? 'is-invalid' : ''}`} value={reprogramacion.id_slot} onChange={handleReprogramChange}>
              <option value="">Selecciona horario</option>
              {slots.map((slot) => (
                <option key={slot.id_slot} value={slot.id_slot}>
                  {new Date(slot.inicio_slot).toLocaleString()} - {slot.cupos_disponibles} cupos
                </option>
              ))}
            </select>
            {errores.id_slot ? <div className="invalid-feedback">{errores.id_slot}</div> : null}
          </div>
          <div className="col-12">
            <label className="form-label fw-semibold" htmlFor="motivo_reprogramar">Motivo opcional</label>
            <input id="motivo_reprogramar" name="motivo" className="form-control rounded-4" value={reprogramacion.motivo} onChange={handleReprogramChange} />
          </div>
          <div className="col-12">
            <button className="btn btn-primary rounded-pill fw-bold" type="button" disabled={loading} onClick={submitReprogram}>
              Reprogramar cita
            </button>
          </div>
        </div>
      ) : null}
    </div>
  );
}
