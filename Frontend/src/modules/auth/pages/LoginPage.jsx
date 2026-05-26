import { useState } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';

import { FormField } from '../../../components/FormField.jsx';
import { useAuth } from '../../../context/AuthContext.jsx';
import { getHomePathForRole } from '../../../routes/roleAccess.js';

const initialForm = {
  usuario: '',
  password: '',
};

export function LoginPage() {
  const [form, setForm] = useState(initialForm);
  const [errores, setErrores] = useState({});
  const [mensajeError, setMensajeError] = useState('');
  const [enviando, setEnviando] = useState(false);
  const { autenticado, iniciarSesion, usuarioActual } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();

  const destino = location.state?.from?.pathname || '';

  if (autenticado) {
    return <Navigate to={destino || getHomePathForRole(usuarioActual?.rol)} replace />;
  }

  function handleChange(event) {
    const { name, value } = event.target;
    setForm((current) => ({ ...current, [name]: value }));
    setErrores((current) => ({ ...current, [name]: '' }));
    setMensajeError('');
  }

  function validar() {
    const nuevosErrores = {};

    if (!form.usuario.trim()) {
      nuevosErrores.usuario = 'Ingresa tu usuario.';
    }

    if (!form.password.trim()) {
      nuevosErrores.password = 'Ingresa tu contraseña.';
    }

    setErrores(nuevosErrores);
    return Object.keys(nuevosErrores).length === 0;
  }

  async function handleSubmit(event) {
    event.preventDefault();

    if (!validar()) {
      return;
    }

    setEnviando(true);
    setMensajeError('');

    try {
      const usuario = await iniciarSesion({
        usuario: form.usuario.trim(),
        password: form.password,
      });
      navigate(destino || getHomePathForRole(usuario.rol), { replace: true });
    } catch (error) {
      const status = error.response?.status;
      setMensajeError(
        status === 401
          ? 'Usuario o contraseña inválidos.'
          : 'No se pudo iniciar sesión. Verifica la conexión e inténtalo de nuevo.',
      );
    } finally {
      setEnviando(false);
    }
  }

  return (
    <main className="login-screen">
      <div className="login-background-grid" aria-hidden="true" />
      <section className="login-card" aria-labelledby="login-title">
        <div className="login-art-side" aria-hidden="true">
          <div className="login-art-header">
            <span className="login-brand-icon">
              <i className="bi bi-heart-pulse-fill" />
            </span>
            <div>
              <strong>Clínica SUR</strong>
              <small>Sistema clínico integral</small>
            </div>
          </div>

          <div className="login-art-content">
            <span className="portal-pill">
              <i className="bi bi-shield-lock-fill" />
              Portal seguro
            </span>
            <h2>Gestiona la atención del día con una sesión protegida.</h2>
            <p>Acceso para recepción, médicos, técnicos y administración.</p>
          </div>

          <div className="clinical-snapshot">
            <div className="snapshot-row">
              <span>Turnos</span>
              <strong>En vivo</strong>
            </div>
            <div className="snapshot-row">
              <span>Citas</span>
              <strong>Agenda</strong>
            </div>
            <div className="snapshot-pulse">
              <i className="bi bi-activity" />
            </div>
          </div>

          <div className="art-bubble art-bubble-main">
            <i className="bi bi-clipboard2-pulse-fill" />
          </div>
          <div className="art-bubble art-bubble-small">
            <i className="bi bi-check2-circle" />
          </div>
        </div>

        <div className="login-form-side">
          <div className="brand-block">
            <p className="brand-kicker">Clínica SUR</p>
            <h1 id="login-title">Iniciar sesión</h1>
            <p>Ingresa con tu usuario institucional para continuar.</p>
          </div>

          <form className="login-form" onSubmit={handleSubmit} noValidate>
            <FormField
              id="usuario"
              name="usuario"
              label="Usuario"
              type="text"
              autoComplete="username"
              placeholder="admin"
              value={form.usuario}
              error={errores.usuario}
              onChange={handleChange}
            />
            <FormField
              id="password"
              name="password"
              label="Contraseña"
              type="password"
              autoComplete="current-password"
              placeholder="Ingresa tu contraseña"
              value={form.password}
              error={errores.password}
              onChange={handleChange}
            />

            {mensajeError ? (
              <div className="alert alert-danger rounded-4 mb-0">
                <i className="bi bi-exclamation-circle me-2" />
                {mensajeError}
              </div>
            ) : null}

            <button className="btn btn-primary btn-lg rounded-pill fw-bold w-100" type="submit" disabled={enviando}>
              {enviando ? (
                <>
                  <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />
                  Validando...
                </>
              ) : (
                <>
                  <i className="bi bi-box-arrow-in-right me-2" />
                  Iniciar sesión
                </>
              )}
            </button>
          </form>

          <div className="login-support">
            <i className="bi bi-lock-fill" />
            <span>Sesión protegida con credenciales autorizadas.</span>
          </div>
        </div>
      </section>
    </main>
  );
}
