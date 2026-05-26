import { useEffect, useMemo, useState } from 'react';

import { CrudPanel } from '../../admin/components/CrudPanel.jsx';
import { adminConfigs, adminTabs } from '../../admin/adminConfigs.js';
import { crearEmpleadoConPerfil, listarEntidad } from '../../admin/services/adminCrudService.js';

export function AdminPanelPage() {
  const [activeTab, setActiveTab] = useState('pacientes');
  const [patientMode, setPatientMode] = useState('registrar');
  const [employeeMode, setEmployeeMode] = useState('registrar');
  const [catalogs, setCatalogs] = useState({});

  useEffect(() => {
    async function loadCatalogs() {
      const [roles, especialidades, principios] = await Promise.all([
        listarEntidad('/roles', { activo: true }),
        listarEntidad('/catalogos/especialidades'),
        listarEntidad('/catalogos/principios-activos'),
      ]);

      setCatalogs({
        roles: roles.map((item) => ({ value: item.IdRol, label: item.Nombre, code: item.Codigo })),
        especialidades: especialidades.map((item) => ({ value: item.IdEspecialidad, label: item.Nombre })),
        principios: principios.map((item) => ({ value: item.IdPrincipioActivo, label: item.Nombre })),
      });
    }

    loadCatalogs().catch(() => {});
  }, []);

  const activeConfig = useMemo(() => adminConfigs[activeTab], [activeTab]);
  const adminSections = useMemo(() => [
    {
      key: 'Atención',
      title: 'Atención al paciente',
      description: 'Información base para recibir, identificar y atender personas.',
      icon: 'bi-people-fill',
      items: adminTabs.filter(([, , group]) => group === 'Atención'),
    },
    {
      key: 'Personal',
      title: 'Personal y accesos',
      description: 'Empleados, médicos y roles para ingresar al sistema.',
      icon: 'bi-person-badge-fill',
      items: adminTabs.filter(([, , group]) => group === 'Personal'),
    },
    {
      key: 'Clínica',
      title: 'Servicios de la clínica',
      description: 'Sedes, especialidades, servicios y diagnósticos disponibles.',
      icon: 'bi-hospital-fill',
      items: adminTabs.filter(([, , group]) => group === 'Clínica'),
    },
    {
      key: 'Farmacia',
      title: 'Farmacia',
      description: 'Medicamentos y principios activos usados en recetas.',
      icon: 'bi-capsule-pill',
      items: adminTabs.filter(([, , group]) => group === 'Farmacia'),
    },
  ], []);
  const activeSection = adminSections.find((section) => section.items.some(([key]) => key === activeTab));

  return (
    <div className="citas-page">
      <div className="admin-console">
        <nav className="module-navbar" aria-label="Módulos de administración">
          {adminSections.map((section) => (
            <button
              className={`module-nav-item ${activeSection?.key === section.key ? 'active' : ''}`}
              key={section.key}
              type="button"
              onClick={() => setActiveTab(section.items[0][0])}
            >
              <span className="module-nav-icon">
                <i className={`bi ${section.icon}`} />
              </span>
              <span>
                <strong>{section.title}</strong>
                <small>{section.description}</small>
              </span>
            </button>
          ))}
        </nav>

        <nav className="module-subnav" aria-label="Opciones del módulo seleccionado">
          {activeTab === 'pacientes' ? (
            <>
              <button className={patientMode === 'registrar' ? 'active' : ''} type="button" onClick={() => setPatientMode('registrar')}>
                <i className="bi bi-person-plus" />
                <span>Registrar paciente</span>
              </button>
              <button className={patientMode === 'crud' ? 'active' : ''} type="button" onClick={() => setPatientMode('crud')}>
                <i className="bi bi-people" />
                <span>Pacientes</span>
              </button>
              <button className={patientMode === 'buscar' ? 'active' : ''} type="button" onClick={() => setPatientMode('buscar')}>
                <i className="bi bi-search" />
                <span>Buscar</span>
              </button>
            </>
          ) : activeTab === 'usuarios' ? (
            <>
              <button className={employeeMode === 'registrar' ? 'active' : ''} type="button" onClick={() => setEmployeeMode('registrar')}>
                <i className="bi bi-person-plus" />
                <span>Registrar empleado</span>
              </button>
              <button className={employeeMode === 'crud' ? 'active' : ''} type="button" onClick={() => setEmployeeMode('crud')}>
                <i className="bi bi-person-badge" />
                <span>Empleados</span>
              </button>
              <button className={employeeMode === 'buscar' ? 'active' : ''} type="button" onClick={() => setEmployeeMode('buscar')}>
                <i className="bi bi-search" />
                <span>Buscar</span>
              </button>
            </>
          ) : activeSection?.items.map(([key, label]) => (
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
        </nav>

        <div className="admin-management-layout">
          <CrudPanel
            config={activeConfig}
            catalogs={catalogs}
            customCreate={activeConfig.customCreate === 'empleadoConPerfil' ? (payload) => crearEmpleadoConPerfil(payload, catalogs.roles) : null}
            viewMode={activeTab === 'pacientes' ? patientMode : activeTab === 'usuarios' ? employeeMode : 'full'}
            layoutVariant={activeSection?.key === 'Clínica' ? 'balanced' : 'default'}
          />
        </div>
      </div>
    </div>
  );
}

function getTabIcon(key) {
  const icons = {
    pacientes: 'bi-people',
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
