import { createContext, useContext, useEffect, useMemo, useState } from 'react';

import { getCurrentUser, login as loginRequest } from '../modules/auth/services/authService.js';
import { clearToken, getToken, saveToken } from '../utils/tokenStorage.js';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [usuarioActual, setUsuarioActual] = useState(null);
  const [token, setToken] = useState(() => getToken());
  const [cargandoSesion, setCargandoSesion] = useState(Boolean(getToken()));

  useEffect(() => {
    let activo = true;

    async function cargarSesion() {
      if (!token) {
        setCargandoSesion(false);
        return;
      }

      try {
        const usuario = await getCurrentUser();
        if (activo) {
          setUsuarioActual(usuario);
        }
      } catch {
        clearToken();
        if (activo) {
          setToken(null);
          setUsuarioActual(null);
        }
      } finally {
        if (activo) {
          setCargandoSesion(false);
        }
      }
    }

    cargarSesion();

    return () => {
      activo = false;
    };
  }, [token]);

  async function iniciarSesion(credenciales) {
    const respuesta = await loginRequest(credenciales);
    saveToken(respuesta.access_token);
    setToken(respuesta.access_token);

    const usuario = await getCurrentUser();
    setUsuarioActual(usuario);

    return usuario;
  }

  function cerrarSesion() {
    clearToken();
    setToken(null);
    setUsuarioActual(null);
  }

  const value = useMemo(
    () => ({
      usuarioActual,
      token,
      cargandoSesion,
      autenticado: Boolean(token && usuarioActual),
      iniciarSesion,
      cerrarSesion,
    }),
    [usuarioActual, token, cargandoSesion],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const context = useContext(AuthContext);

  if (!context) {
    throw new Error('useAuth debe usarse dentro de AuthProvider');
  }

  return context;
}
