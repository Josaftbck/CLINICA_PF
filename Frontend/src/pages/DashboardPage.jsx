import { useAuth } from '../context/AuthContext.jsx';

export function DashboardPage() {
  const { usuarioActual } = useAuth();

  return (
    <section className="row g-4">
      <div className="col-12 col-xl-7">
        <div className="soft-card hero-card h-100">
          <div>
            <p className="section-label">Inicio</p>
            <h2>Bienvenido, {usuarioActual?.nombre_completo || usuarioActual?.usuario}</h2>
            <p>
              Selecciona una opción del menú para continuar con la atención de pacientes o la administración de la clínica.
            </p>
          </div>
          <div className="medical-illustration" aria-hidden="true">
            <i className="bi bi-clipboard2-pulse" />
            <i className="bi bi-capsule-pill" />
            <i className="bi bi-heart-pulse" />
          </div>
        </div>
      </div>

      <div className="col-12 col-xl-5">
        <div className="soft-card h-100">
          <p className="section-label">Tu cuenta</p>
          <dl className="session-list">
            <div>
              <dt>Usuario</dt>
              <dd>{usuarioActual?.usuario}</dd>
            </div>
            <div>
              <dt>Rol</dt>
              <dd>{usuarioActual?.rol_nombre || usuarioActual?.rol}</dd>
            </div>
            <div>
              <dt>Correo</dt>
              <dd>{usuarioActual?.correo || 'Sin correo registrado'}</dd>
            </div>
          </dl>
        </div>
      </div>
    </section>
  );
}
