import { NavLink, Outlet } from 'react-router-dom';

import { useAuth } from '../context/AuthContext.jsx';

export function MainLayout() {
  const { cerrarSesion, usuarioActual } = useAuth();

  return (
    <div className="app-shell d-flex">
      <aside className="sidebar">
        <div className="sidebar-brand">
          <div className="brand-icon">
            <i className="bi bi-heart-pulse-fill" />
          </div>
          <div>
            <strong>Clínica SUR</strong>
            <span>Atención y administración</span>
          </div>
        </div>

        <nav className="sidebar-nav" aria-label="Navegación principal">
          <NavLink to="/dashboard" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-grid-1x2-fill" />
            Inicio
          </NavLink>
          <NavLink to="/citas" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-calendar2-heart-fill" />
            Agenda
          </NavLink>
          <NavLink to="/turnos" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-ticket-perforated-fill" />
            Turnos
          </NavLink>
          <NavLink to="/clinica" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-clipboard2-pulse-fill" />
            Consulta
          </NavLink>
          <NavLink to="/recepcion?sedeId=1" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-person-lines-fill" />
            Recepción
          </NavLink>
          <NavLink to="/doctor?medicoId=1" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-heart-pulse-fill" />
            Médico
          </NavLink>
          <NavLink to="/admin" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
            <i className="bi bi-speedometer2" />
            Administración
          </NavLink>
        </nav>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div>
            <p className="topbar-kicker">Clínica</p>
            <h1>Clínica SUR</h1>
          </div>
          <div className="topbar-user">
            <span>
              <i className="bi bi-person-circle me-2" />
              {usuarioActual?.nombre_completo || usuarioActual?.usuario}
            </span>
            <button className="btn btn-outline-primary rounded-pill fw-semibold" type="button" onClick={cerrarSesion}>
              <i className="bi bi-box-arrow-right me-2" />
              Cerrar sesión
            </button>
          </div>
        </header>
        <main className="app-content">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
