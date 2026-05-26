import { NavLink, Outlet } from 'react-router-dom';

import { useAuth } from '../context/AuthContext.jsx';
import { canAccess, NAV_ITEMS, ROLE_LABELS } from '../routes/roleAccess.js';

export function MainLayout() {
  const { cerrarSesion, usuarioActual } = useAuth();
  const visibleItems = NAV_ITEMS.filter((item) => canAccess(usuarioActual?.rol, item.roles));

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
          {visibleItems.map((item) => (
            <NavLink key={item.to} to={item.to} className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
              <i className={`bi ${item.icon}`} />
              {item.label}
            </NavLink>
          ))}
        </nav>
        <div className="sidebar-session">
          <span>Sesión</span>
          <button className="sidebar-link sidebar-logout" type="button" onClick={cerrarSesion}>
            <i className="bi bi-box-arrow-right" />
            Cerrar sesión
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div className="topbar-user">
            <span>
              <i className="bi bi-person-circle me-2" />
              {usuarioActual?.nombre_completo || usuarioActual?.usuario}
              <small>{ROLE_LABELS[usuarioActual?.rol] || usuarioActual?.rol}</small>
            </span>
          </div>
        </header>
        <main className="app-content">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
