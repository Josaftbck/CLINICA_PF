import { Navigate, Outlet, useLocation } from 'react-router-dom';

import { useAuth } from '../context/AuthContext.jsx';
import { canAccess } from './roleAccess.js';

export function ProtectedRoute({ allowedRoles }) {
  const { autenticado, cargandoSesion, usuarioActual } = useAuth();
  const location = useLocation();

  if (cargandoSesion) {
    return (
      <div className="screen-center">
        <div className="loading-box">Validando sesión...</div>
      </div>
    );
  }

  if (!autenticado) {
    return <Navigate to="/login" replace state={{ from: location }} />;
  }

  if (allowedRoles?.length && !canAccess(usuarioActual?.rol, allowedRoles)) {
    return <Navigate to="/sin-permiso" replace state={{ from: location }} />;
  }

  return <Outlet />;
}
