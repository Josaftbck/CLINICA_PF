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

function roleCodeFromForm(form, catalogs) {
  return catalogs.roles?.find((role) => Number(role.value) === Number(form.id_rol))?.code;
}

function rowStatus(row) {
  const active = row.Activo ?? row.activo ?? true;
  return active ? 'Activo' : 'Inactivo';
}

const patientFieldGroups = [
  {
    title: 'Identificación',
    fields: ['dpi_o_documento', 'nombres', 'apellidos', 'fecha_nacimiento', 'sexo'],
  },
  {
    title: 'Contacto',
    fields: ['telefono', 'correo', 'direccion'],
  },
  {
    title: 'Prioridad de atención',
    fields: ['es_embarazada', 'tiene_discapacidad', 'es_adulto_mayor'],
  },
];

export function CrudPanel({ config, catalogs = {}, customCreate, viewMode = 'full', layoutVariant = 'default' }) {
  const [rows, setRows] = useState([]);
  const [form, setForm] = useState(() => emptyForm(config.fields));
  const [editForm, setEditForm] = useState(() => emptyForm(config.fields));
  const [editingRow, setEditingRow] = useState(null);
  const [message, setMessage] = useState(null);
  const [loading, setLoading] = useState(false);
  const [search, setSearch] = useState('');

  const roleCode = roleCodeFromForm(form, catalogs);
  const visibleFields = useMemo(() => (
    config.fields.filter((field) => !field.hidden && (!field.showWhen || field.showWhen({ form, catalogs, roleCode })))
  ), [catalogs, config.fields, form, roleCode]);
  const filteredRows = useMemo(() => {
    const term = search.trim().toLowerCase();
    if (!term) return rows;
    return rows.filter((row) => (
      config.columns.some((column) => String(row[column.key] ?? '').toLowerCase().includes(term))
    ));
  }, [config.columns, rows, search]);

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

  function handleEditChange(event) {
    const { name, value, type, checked } = event.target;
    setEditForm((prev) => ({ ...prev, [name]: type === 'checkbox' ? checked : value }));
  }

  function editRow(row) {
    const next = emptyForm(config.fields);
    config.fields.forEach((field) => {
      next[field.name] = row[field.db] ?? row[field.name] ?? field.defaultValue ?? '';
    });
    setEditingRow(row);
    setEditForm(next);
  }

  async function handleSubmit(event) {
    event.preventDefault();
    setLoading(true);
    setMessage(null);
    try {
      const payload = normalizePayload(form, visibleFields);
      if (customCreate) {
        await customCreate(payload);
        setMessage({ type: 'success', text: `${config.singular} creado.` });
      } else {
        await crearEntidad(config.endpoint, payload);
        setMessage({ type: 'success', text: `${config.singular} creado.` });
      }
      setForm(emptyForm(config.fields));
      await refresh();
    } catch (error) {
      setMessage({ type: 'danger', text: error.response?.data?.detail || 'No se pudo guardar.' });
    } finally {
      setLoading(false);
    }
  }

  async function handleEditSubmit(event) {
    event.preventDefault();
    if (!editingRow) return;

    setLoading(true);
    setMessage(null);
    try {
      if (config.updateDisabled) {
        setMessage({ type: 'danger', text: `La edición directa de ${config.singular} se maneja desde sus datos relacionados.` });
      } else {
        await actualizarEntidad(config.endpoint, getRowId(editingRow, config.idKey), normalizePayload(editForm, config.fields));
        setMessage({ type: 'success', text: `${config.singular} actualizado.` });
      }
      closeEditor();
      await refresh();
    } catch (error) {
      setMessage({ type: 'danger', text: error.response?.data?.detail || 'No se pudo guardar.' });
    } finally {
      setLoading(false);
    }
  }

  function closeEditor() {
    setEditingRow(null);
    setEditForm(emptyForm(config.fields));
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

  function renderField(field, currentForm, onChange, editing = false) {
    return (
      <label key={field.name} className="field-block">
        <span>{field.label}</span>
        {field.type === 'select' ? (
          <select className="form-select rounded-4 mt-1" name={field.name} value={currentForm[field.name] ?? ''} onChange={onChange} required={field.required}>
            <option value="">Selecciona</option>
            {(catalogs[field.catalog] || field.options || []).map((option) => (
              <option key={option.value} value={option.value}>{option.label}</option>
            ))}
          </select>
        ) : field.type === 'boolean' ? (
          <select className="form-select rounded-4 mt-1" name={field.name} value={String(currentForm[field.name] ?? false)} onChange={onChange}>
            <option value="false">No</option>
            <option value="true">Sí</option>
          </select>
        ) : (
          <input
            className="form-control rounded-4 mt-1"
            name={field.name}
            type={field.inputType || 'text'}
            value={currentForm[field.name] ?? ''}
            onChange={onChange}
            required={editing ? field.required : field.required || field.requiredOnCreateOnly}
          />
        )}
      </label>
    );
  }

  function renderCreateForm() {
    const patientGroups = config.idKey === 'IdPaciente'
      ? patientFieldGroups.map((group) => ({
          ...group,
          fields: group.fields
            .map((name) => visibleFields.find((field) => field.name === name))
            .filter(Boolean),
        }))
      : [{ title: 'Datos principales', fields: visibleFields }];

    return (
      <section id="admin-form" className="management-form-panel">
        <div className="section-header">
          <div>
            <p className="section-label">Nuevo registro</p>
            <h3 className="card-title mb-1">{config.actionLabel || `Agregar ${config.singular}`}</h3>
            <p>{config.description || 'Completa los campos necesarios para guardar la información.'}</p>
          </div>
        </div>

        {message && viewMode !== 'crud' ? (
          <div className={`alert alert-${message.type} rounded-4`}>{message.text}</div>
        ) : null}

        <form className={`management-form ${config.idKey === 'IdPaciente' ? 'patient-form-layout' : ''}`} onSubmit={handleSubmit}>
          {config.idKey === 'IdPaciente' ? (
            <>
              <div className="patient-form-main">
                {patientGroups.filter((group) => group.title !== 'Prioridad de atención').map((group) => (
                  <fieldset className="form-section" key={group.title}>
                    <legend>{group.title}</legend>
                    <div className="form-section-grid">
                      {group.fields.map((field) => renderField(field, form, handleChange))}
                    </div>
                  </fieldset>
                ))}
              </div>
              <aside className="patient-priority-panel">
                {patientGroups.filter((group) => group.title === 'Prioridad de atención').map((group) => (
                  <fieldset className="form-section priority-section" key={group.title}>
                    <legend>{group.title}</legend>
                    <p>Marca condiciones que ayudan a recepción a priorizar la atención.</p>
                    <div className="priority-fields">
                      {group.fields.map((field) => renderField(field, form, handleChange))}
                    </div>
                  </fieldset>
                ))}
              </aside>
            </>
          ) : patientGroups.map((group) => (
              <fieldset className="form-section" key={group.title}>
                <legend>{group.title}</legend>
                <div className="form-section-grid">
                  {group.fields.map((field) => renderField(field, form, handleChange))}
                </div>
              </fieldset>
            ))}
          <button className="btn btn-primary rounded-pill fw-bold" type="submit" disabled={loading}>
            <i className="bi bi-save me-2" />
            {config.actionLabel || `Guardar ${config.singular}`}
          </button>
        </form>
      </section>
    );
  }

  function renderRecordsPanel(compact = false) {
    return (
      <section id="admin-records" className="management-list-panel">
        <div className="section-header">
          <div>
            <p className="section-label">{compact ? 'Resultado de búsqueda' : 'Registros guardados'}</p>
            <h3 className="card-title mb-1">{config.title}</h3>
            <p>{loading ? 'Cargando información...' : `${filteredRows.length} de ${rows.length} registro(s)`}</p>
          </div>
          <div className="record-tools">
            <label className="record-search" htmlFor="admin-search">
              <i className="bi bi-search" />
              <input id="admin-search" value={search} onChange={(event) => setSearch(event.target.value)} placeholder={`Buscar ${config.title.toLowerCase()}`} />
            </label>
            {!compact ? (
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={refresh}>
                <i className="bi bi-arrow-clockwise me-2" />
                Actualizar
              </button>
            ) : null}
          </div>
        </div>

        {message && viewMode === 'crud' ? (
          <div className={`alert alert-${message.type} rounded-4`}>{message.text}</div>
        ) : null}

        {filteredRows.length ? (
          <div className="management-records">
            {filteredRows.map((row) => (
              <article className="management-record" key={getRowId(row, config.idKey)}>
                <div className="record-main">
                  <span className={`record-status ${rowStatus(row) === 'Activo' ? 'active' : ''}`}>{rowStatus(row)}</span>
                  <div className="record-fields">
                    {config.columns.map((column) => (
                      <div key={column.key}>
                        <small>{column.label}</small>
                        <strong>{displayCell(row[column.key], column) || 'Sin dato'}</strong>
                      </div>
                    ))}
                  </div>
                </div>
                {!compact ? (
                  <div className="crud-actions">
                    <button className="btn btn-sm btn-outline-primary rounded-pill fw-semibold" type="button" onClick={() => editRow(row)}>
                      <i className="bi bi-pencil-square me-1" />
                      Editar
                    </button>
                    {config.hasActive !== false ? (
                      <button className="btn btn-sm btn-light rounded-pill fw-semibold" type="button" onClick={() => toggleActive(row)}>
                        <i className={`bi ${(row.Activo ?? true) ? 'bi-pause-circle' : 'bi-check2-circle'} me-1`} />
                        {(row.Activo ?? true) ? 'Desactivar' : 'Activar'}
                      </button>
                    ) : null}
                  </div>
                ) : null}
              </article>
            ))}
          </div>
        ) : (
          <div className="empty-state">
            <i className="bi bi-folder2-open" />
            <h3>{search ? 'No encontramos resultados' : config.emptyText || 'No hay registros todavía'}</h3>
            <p>{search ? 'Prueba con otro nombre, código o documento.' : 'Cuando guardes información nueva aparecerá en esta lista.'}</p>
          </div>
        )}
      </section>
    );
  }

  return (
    <main className={`management-workspace management-mode-${viewMode} management-layout-${layoutVariant}`}>
      {viewMode === 'registrar' ? renderCreateForm() : null}
      {viewMode === 'crud' ? renderRecordsPanel(false) : null}
      {viewMode === 'buscar' ? renderRecordsPanel(true) : null}
      {viewMode === 'full' ? (
        <>
          {renderCreateForm()}
          {renderRecordsPanel(false)}
        </>
      ) : null}

      {editingRow ? (
        <div className="edit-modal-backdrop" role="presentation">
          <section className="edit-modal" role="dialog" aria-modal="true" aria-labelledby="edit-modal-title">
            <div className="section-header">
              <div>
                <p className="section-label">Editar registro</p>
                <h3 id="edit-modal-title" className="card-title mb-1">Actualizar {config.singular}</h3>
                <p>Modifica solo los datos necesarios y guarda los cambios.</p>
              </div>
              <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={closeEditor}>
                <i className="bi bi-x-lg me-2" />
                Cerrar
              </button>
            </div>

            <form className="management-form edit-form-grid" onSubmit={handleEditSubmit}>
              {visibleFields.map((field) => (
                renderField(field, editForm, handleEditChange, true)
              ))}
              <div className="edit-modal-actions">
                <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={closeEditor}>Cancelar</button>
                <button className="btn btn-primary rounded-pill fw-bold" type="submit" disabled={loading}>
                  <i className="bi bi-save me-2" />
                  Guardar cambios
                </button>
              </div>
            </form>
          </section>
        </div>
      ) : null}
    </main>
  );
}
