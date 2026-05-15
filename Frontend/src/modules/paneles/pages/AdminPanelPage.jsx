import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';

import { CrudPanel } from '../../admin/components/CrudPanel.jsx';
import { adminConfigs, adminTabs } from '../../admin/adminConfigs.js';
import { crearMedicoConUsuario, listarEntidad } from '../../admin/services/adminCrudService.js';
import { useRealtimeChannel } from '../hooks/useRealtimeChannel.js';
import { obtenerPanelAdmin } from '../services/panelesService.js';
import { connectionLabel, eventLabel, metricLabel } from '../utils/displayLabels.js';

export function AdminPanelPage() {
  const [metricas, setMetricas] = useState({});
  const [eventos, setEventos] = useState([]);
  const [activeTab, setActiveTab] = useState('pacientes');
  const [catalogs, setCatalogs] = useState({});

  const refresh = useCallback(() => {
    obtenerPanelAdmin().then(setMetricas).catch(() => {});
  }, []);

  const { status } = useRealtimeChannel('/ws/admin', useCallback((message) => {
    setEventos((prev) => [message, ...prev].slice(0, 12));
    refresh();
  }, [refresh]));

  useEffect(() => refresh(), [refresh]);

  useEffect(() => {
    async function loadCatalogs() {
      const [roles, especialidades, principios] = await Promise.all([
        listarEntidad('/roles', { activo: true }),
        listarEntidad('/catalogos/especialidades'),
        listarEntidad('/catalogos/principios-activos'),
      ]);

      setCatalogs({
        roles: roles.map((item) => ({ value: item.IdRol, label: item.Nombre })),
        especialidades: especialidades.map((item) => ({ value: item.IdEspecialidad, label: item.Nombre })),
        principios: principios.map((item) => ({ value: item.IdPrincipioActivo, label: item.Nombre })),
      });
    }

    loadCatalogs().catch(() => {});
  }, []);

  const activeConfig = useMemo(() => adminConfigs[activeTab], [activeTab]);
  const groupedTabs = useMemo(() => {
    return adminTabs.reduce((groups, [key, label, group]) => {
      groups[group] = [...(groups[group] || []), [key, label]];
      return groups;
    }, {});
  }, []);

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Administración</p>
          <h2>Control de la clínica</h2>
          <p>Consulta el movimiento del día y administra la información que usa el personal.</p>
        </div>
        <span className="live-pill">{connectionLabel(status)}</span>
      </div>

      <div className="row g-3 mb-4">
        {Object.entries(metricas).map(([label, value]) => (
          <div className="col-12 col-md-3" key={label}>
            <div className="stat-card">
              <i className="bi bi-activity" />
              <span>{metricLabel(label)}</span>
              <strong>{value}</strong>
            </div>
          </div>
        ))}
      </div>

      <div className="row g-4">
        <div className="col-12 col-xl-7">
          <div className="soft-card">
            <h3 className="card-title mb-3">Actividad reciente</h3>
            <div className="event-feed">
              {eventos.length ? eventos.map((evento, index) => (
                <article key={`${evento.type}-${index}`}>
                  <strong>{eventLabel(evento.type)}</strong>
                  <small>{new Date().toLocaleTimeString()}</small>
                </article>
              )) : <p>Sin eventos recientes.</p>}
            </div>
          </div>
        </div>
        <div className="col-12 col-xl-5">
          <div className="soft-card">
            <h3 className="card-title mb-3">Accesos rápidos</h3>
            <div className="admin-links">
              <Link to="/recepcion?sedeId=1"><i className="bi bi-person-lines-fill" />Recepción</Link>
              <Link to="/pantalla-espera?sedeId=1&servicioId=1"><i className="bi bi-display" />Pantalla de espera</Link>
              <Link to="/doctor?medicoId=1"><i className="bi bi-heart-pulse" />Médico</Link>
              <Link to="/turnos"><i className="bi bi-ticket-perforated" />Turnos</Link>
            </div>
          </div>
        </div>
      </div>

      <div className="clinic-management mt-4">
        <div className="section-header">
          <div>
            <p className="section-label">Administración de la clínica</p>
            <h3 className="card-title mb-1">Información que usa el personal todos los días</h3>
            <p>Elige qué información quieres crear o actualizar desde esta misma pantalla.</p>
          </div>
        </div>
        <div className="management-groups">
          {Object.entries(groupedTabs).map(([group, tabs]) => (
            <section className="management-group" key={group}>
              <h4>{group}</h4>
              <div>
                {tabs.map(([key, label]) => (
                  <button
                    className={key === activeTab ? 'active' : ''}
                    key={key}
                    type="button"
                    onClick={() => setActiveTab(key)}
                  >
                    <i className={`bi ${getTabIcon(key)}`} />
                    <span>{label}</span>
                  </button>
                ))}
              </div>
            </section>
          ))}
        </div>
      </div>

      <CrudPanel
        config={activeConfig}
        catalogs={catalogs}
        customCreate={activeConfig.customCreate === 'medicoConUsuario' ? crearMedicoConUsuario : null}
      />
    </div>
  );
}

function getTabIcon(key) {
  const icons = {
    pacientes: 'bi-people',
    doctores: 'bi-heart-pulse',
    usuarios: 'bi-person-badge',
    medicamentos: 'bi-capsule',
    principios: 'bi-droplet',
    sedes: 'bi-hospital',
    especialidades: 'bi-diagram-3',
    servicios: 'bi-clipboard2-pulse',
    diagnosticos: 'bi-journal-medical',
  };
  return icons[key] || 'bi-folder';
}
