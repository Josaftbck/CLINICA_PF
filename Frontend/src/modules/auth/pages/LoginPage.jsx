import { useState } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';

import { FormField } from '../../../components/FormField.jsx';
import { useAuth } from '../../../context/AuthContext.jsx';

const initialForm = {
  usuario: '',
  password: '',
};

export function LoginPage() {
  const [form, setForm] = useState(initialForm);
  const [errores, setErrores] = useState({});
  const [mensajeError, setMensajeError] = useState('');
  const [enviando, setEnviando] = useState(false);
  const { autenticado, iniciarSesion } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();

  const destino = location.state?.from?.pathname || '/dashboard';

  if (autenticado) {
    return <Navigate to={destino} replace />;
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
      await iniciarSesion({
        usuario: form.usuario.trim(),
        password: form.password,
      });
      navigate(destino, { replace: true });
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
      <section className="login-card" aria-labelledby="login-title">
        <div className="login-form-side">
          <div className="brand-block">
            <span className="login-brand-icon">
              <i className="bi bi-heart-pulse-fill" />
            </span>
            <p className="brand-kicker">Clínica SUR</p>
            <h1 id="login-title">Iniciar sesión</h1>
            <p>Acceso seguro para gestionar la operación clínica.</p>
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
        </div>

        <div className="login-art-side" aria-hidden="true">
          <div className="doctor-card">
            <i className="bi bi-person-badge-fill" />
            <span>Portal médico</span>
          </div>
          <div className="art-bubble art-bubble-main">
            <i className="bi bi-clipboard2-pulse-fill" />
          </div>
          <div className="art-bubble art-bubble-small">
            <i className="bi bi-shield-check" />
          </div>
          <div className="art-person">
            <i className="bi bi-person-vcard" />
          </div>
        </div>
      </section>
    </main>
  );
}
