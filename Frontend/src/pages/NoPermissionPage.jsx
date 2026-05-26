import { Link } from 'react-router-dom';

import { useAuth } from '../context/AuthContext.jsx';
import { getHomePathForRole } from '../routes/roleAccess.js';

export function NoPermissionPage() {
  const { usuarioActual } = useAuth();
  const homePath = getHomePathForRole(usuarioActual?.rol);

  return (
    <section className="soft-card permission-card">
      <div className="empty-state">
        <i className="bi bi-lock-fill" />
        <h2>No tienes permiso para acceder a esta sección</h2>
        <p>Tu usuario tiene acceso solo a las áreas necesarias para tu trabajo diario.</p>
        <Link className="btn btn-primary rounded-pill fw-bold" to={homePath}>
          <i className="bi bi-arrow-left-circle me-2" />
          Volver a mi inicio
        </Link>
      </div>
    </section>
  );
}
