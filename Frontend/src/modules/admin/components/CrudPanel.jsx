import { useEffect, useMemo, useState } from 'react';

import {
  actualizarEntidad,
  cambiarEstadoEntidad,
  crearEntidad,
  listarEntidad,
} from '../services/adminCrudService.js';

function emptyForm(fields) {
  return fields.reduce((acc, field) => ({ ...acc, [field.name]: field.defaultValue ?? '' }), {});
}

function castValue(value, type) {
  if (type === 'number') return value === '' ? null : Number(value);
  if (type === 'boolean') return value === 'true' || value === true;
  return value === '' ? null : value;
}

function normalizePayload(form, fields) {
  return fields.reduce((payload, field) => {
    if (field.readonly) return payload;
    return { ...payload, [field.name]: castValue(form[field.name], field.type) };
  }, {});
}

function getRowId(row, idKey) {
  return row[idKey] ?? row[idKey?.replace(/^Id/, 'id_')];
}

function displayCell(value, column) {
  if (column.boolean) return value ? 'Sí' : 'No';
  if (typeof value === 'boolean') return value ? 'Sí' : 'No';
  return String(value ?? '');
}

export function CrudPanel({ config, catalogs = {}, customCreate }) {
  const [rows, setRows] = useState([]);
  const [form, setForm] = useState(() => emptyForm(config.fields));
  const [editing, setEditing] = useState(null);
  const [message, setMessage] = useState(null);
  const [loading, setLoading] = useState(false);

  const visibleFields = useMemo(() => config.fields.filter((field) => !field.hidden), [config.fields]);

  useEffect(() => {
    refresh();
  }, [config.endpoint]);

  async function refresh() {
    setLoading(true);
    try {
      const data = await listarEntidad(config.endpoint, config.params || {});
      setRows(Array.isArray(data) ? data : []);
    } catch (error) {
      setMessage({ type: 'danger', text: error.response?.data?.detail || 'No se pudo cargar la información.' });
    } finally {
      setLoading(false);
    }
  }

  function handleChange(event) {
    const { name, value, type, checked } = event.target;
    setForm((prev) => ({ ...prev, [name]: type === 'checkbox' ? checked : value }));
  }

  function editRow(row) {
    const next = emptyForm(config.fields);
    config.fields.forEach((field) => {
      next[field.name] = row[field.db] ?? row[field.name] ?? field.defaultValue ?? '';
    });
    setEditing(getRowId(row, config.idKey));
    setForm(next);
  }

  async function handleSubmit(event) {
    event.preventDefault();
    setLoading(true);
    setMessage(null);
    try {
      const payload = normalizePayload(form, config.fields);
      if (editing && config.updateDisabled) {
        setMessage({ type: 'danger', text: `La edición directa de ${config.singular} se maneja desde sus datos relacionados.` });
      } else if (editing) {
        await actualizarEntidad(config.endpoint, editing, payload);
        setMessage({ type: 'success', text: `${config.singular} actualizado.` });
      } else if (customCreate) {
        await customCreate(payload);
        setMessage({ type: 'success', text: `${config.singular} creado.` });
      } else {
        await crearEntidad(config.endpoint, payload);
        setMessage({ type: 'success', text: `${config.singular} creado.` });
      }
      setEditing(null);
      setForm(emptyForm(config.fields));
      await refresh();
    } catch (error) {
      setMessage({ type: 'danger', text: error.response?.data?.detail || 'No se pudo guardar.' });
    } finally {
      setLoading(false);
    }
  }

  async function toggleActive(row) {
    const id = getRowId(row, config.idKey);
    const activo = !(row.Activo ?? row.activo ?? true);
    setLoading(true);
    try {
      await cambiarEstadoEntidad(config.endpoint, id, activo);
      await refresh();
    } catch (error) {
      setMessage({ type: 'danger', text: error.response?.data?.detail || 'No se pudo cambiar estado.' });
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="management-workspace">
      <section className="management-form-panel">
        <div className="section-header">
          <div>
            <p className="section-label">Formulario</p>
            <h3 className="card-title mb-1">{editing ? `Actualizar ${config.singular}` : `Nuevo ${config.singular}`}</h3>
            <p>{config.description || 'Completa los campos necesarios para guardar la información.'}</p>
          </div>
          {editing ? (
            <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={() => { setEditing(null); setForm(emptyForm(config.fields)); }}>
              Cancelar
            </button>
          ) : null}
        </div>

        {message ? (
          <div className={`alert alert-${message.type} rounded-4`}>{message.text}</div>
        ) : null}

        <form className="management-form" onSubmit={handleSubmit}>
          {visibleFields.map((field) => (
            <label key={field.name} className="field-block">
              <span>{field.label}</span>
              {field.type === 'select' ? (
                <select className="form-select rounded-4 mt-1" name={field.name} value={form[field.name] ?? ''} onChange={handleChange} required={field.required}>
                  <option value="">Selecciona</option>
                  {(catalogs[field.catalog] || field.options || []).map((option) => (
                    <option key={option.value} value={option.value}>{option.label}</option>
                  ))}
                </select>
              ) : field.type === 'boolean' ? (
                <select className="form-select rounded-4 mt-1" name={field.name} value={String(form[field.name] ?? false)} onChange={handleChange}>
                  <option value="false">No</option>
                  <option value="true">Sí</option>
                </select>
              ) : (
                <input
                  className="form-control rounded-4 mt-1"
                  name={field.name}
                  type={field.inputType || 'text'}
                  value={form[field.name] ?? ''}
                  onChange={handleChange}
                  required={(field.required || field.requiredOnCreateOnly) && !(editing && field.requiredOnCreateOnly)}
                />
              )}
            </label>
          ))}
          <button className="btn btn-primary rounded-pill fw-bold" type="submit" disabled={loading}>
            <i className="bi bi-save me-2" />
            {editing ? 'Guardar cambios' : `Guardar ${config.singular}`}
          </button>
        </form>
      </section>

      <section className="management-list-panel">
        <div className="section-header">
          <div>
            <p className="section-label">Listado</p>
            <h3 className="card-title mb-1">{config.title}</h3>
            <p>{loading ? 'Cargando información...' : `${rows.length} elemento(s) guardados`}</p>
          </div>
          <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={refresh}>
            <i className="bi bi-arrow-clockwise me-2" />
            Actualizar
          </button>
        </div>

        <div className="management-table-wrap">
          <table className="management-table">
            <thead>
              <tr>
                {config.columns.map((column) => <th key={column.key}>{column.label}</th>)}
                <th>Acciones</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((row) => (
                <tr key={getRowId(row, config.idKey)}>
                  {config.columns.map((column) => <td key={column.key}>{displayCell(row[column.key], column)}</td>)}
                  <td>
                    <div className="crud-actions">
                      <button className="btn btn-sm btn-outline-primary rounded-pill" type="button" onClick={() => editRow(row)}>
                        Editar
                      </button>
                      {config.hasActive !== false ? (
                        <button className="btn btn-sm btn-light rounded-pill" type="button" onClick={() => toggleActive(row)}>
                          {(row.Activo ?? true) ? 'Inactivar' : 'Activar'}
                        </button>
                      ) : null}
                    </div>
                  </td>
                </tr>
              ))}
              {!rows.length ? (
                <tr>
                  <td colSpan={config.columns.length + 1}>Sin registros.</td>
                </tr>
              ) : null}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
