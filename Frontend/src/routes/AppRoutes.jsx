import { Navigate, Route, Routes } from 'react-router-dom';

import { MainLayout } from '../layouts/MainLayout.jsx';
import { DashboardPage } from '../pages/DashboardPage.jsx';
import { LoginPage } from '../modules/auth/pages/LoginPage.jsx';
import { CitasPage } from '../modules/citas/pages/CitasPage.jsx';
import { ClinicaPage } from '../modules/clinica/pages/ClinicaPage.jsx';
import { AdminPanelPage } from '../modules/paneles/pages/AdminPanelPage.jsx';
import { DoctorPanelPage } from '../modules/paneles/pages/DoctorPanelPage.jsx';
import { EstacionPage } from '../modules/paneles/pages/EstacionPage.jsx';
import { PantallaEsperaPage } from '../modules/paneles/pages/PantallaEsperaPage.jsx';
import { RecepcionPage } from '../modules/paneles/pages/RecepcionPage.jsx';
import { TurnosPage } from '../modules/turnos/pages/TurnosPage.jsx';
import { ProtectedRoute } from './ProtectedRoute.jsx';

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/pantalla-espera" element={<PantallaEsperaPage />} />
      <Route element={<ProtectedRoute />}>
        <Route element={<MainLayout />}>
          <Route path="/dashboard" element={<DashboardPage />} />
          <Route path="/citas" element={<CitasPage />} />
          <Route path="/turnos" element={<TurnosPage />} />
          <Route path="/clinica" element={<ClinicaPage />} />
          <Route path="/recepcion" element={<RecepcionPage />} />
          <Route path="/doctor" element={<DoctorPanelPage />} />
          <Route path="/admin" element={<AdminPanelPage />} />
          <Route path="/estacion/:estacionId" element={<EstacionPage />} />
        </Route>
      </Route>
      <Route path="/" element={<Navigate to="/dashboard" replace />} />
      <Route path="*" element={<Navigate to="/dashboard" replace />} />
    </Routes>
  );
}
