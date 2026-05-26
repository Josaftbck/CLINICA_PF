import { Navigate, Route, Routes } from 'react-router-dom';

import { MainLayout } from '../layouts/MainLayout.jsx';
import { DashboardPage } from '../pages/DashboardPage.jsx';
import { NoPermissionPage } from '../pages/NoPermissionPage.jsx';
import { LoginPage } from '../modules/auth/pages/LoginPage.jsx';
import { CitasPage } from '../modules/citas/pages/CitasPage.jsx';
import { ClinicaPage } from '../modules/clinica/pages/ClinicaPage.jsx';
import { IngresoPage } from '../modules/ingreso/pages/IngresoPage.jsx';
import { AuditoriaPage } from '../modules/paneles/pages/AuditoriaPage.jsx';
import { AdminPanelPage } from '../modules/paneles/pages/AdminPanelPage.jsx';
import { DoctorPanelPage } from '../modules/paneles/pages/DoctorPanelPage.jsx';
import { EstacionPage } from '../modules/paneles/pages/EstacionPage.jsx';
import { PantallaEsperaPage } from '../modules/paneles/pages/PantallaEsperaPage.jsx';
import { RecepcionPage } from '../modules/paneles/pages/RecepcionPage.jsx';
import { ReportesPage } from '../modules/paneles/pages/ReportesPage.jsx';
import { TecnicoPage } from '../modules/paneles/pages/TecnicoPage.jsx';
import { TurnosPage } from '../modules/turnos/pages/TurnosPage.jsx';
import { ProtectedRoute } from './ProtectedRoute.jsx';
import { ROUTE_ROLES } from './roleAccess.js';

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/pantalla-espera" element={<PantallaEsperaPage />} />
      <Route element={<ProtectedRoute />}>
        <Route element={<MainLayout />}>
          <Route path="/sin-permiso" element={<NoPermissionPage />} />
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/dashboard']} />}>
            <Route path="/dashboard" element={<DashboardPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/citas']} />}>
            <Route path="/citas" element={<CitasPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/ingreso']} />}>
            <Route path="/ingreso" element={<IngresoPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/sala-espera']} />}>
            <Route path="/sala-espera" element={<TurnosPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/turnos']} />}>
            <Route path="/turnos" element={<TurnosPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/clinica']} />}>
            <Route path="/clinica" element={<ClinicaPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/recepcion']} />}>
            <Route path="/recepcion" element={<RecepcionPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/doctor']} />}>
            <Route path="/doctor" element={<DoctorPanelPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/admin']} />}>
            <Route path="/admin" element={<AdminPanelPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/estacion/:estacionId']} />}>
            <Route path="/estacion/:estacionId" element={<EstacionPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/tecnico']} />}>
            <Route path="/tecnico" element={<TecnicoPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/auditoria']} />}>
            <Route path="/auditoria" element={<AuditoriaPage />} />
          </Route>
          <Route element={<ProtectedRoute allowedRoles={ROUTE_ROLES['/reportes']} />}>
            <Route path="/reportes" element={<ReportesPage />} />
          </Route>
        </Route>
      </Route>
      <Route path="/" element={<Navigate to="/dashboard" replace />} />
      <Route path="*" element={<Navigate to="/dashboard" replace />} />
    </Routes>
  );
}
