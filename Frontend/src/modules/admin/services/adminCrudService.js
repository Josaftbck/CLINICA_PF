import { apiClient } from '../../../services/apiClient.js';

export async function listarEntidad(endpoint, params = {}) {
  const { data } = await apiClient.get(endpoint, { params });
  return data;
}

export async function crearEntidad(endpoint, payload) {
  const { data } = await apiClient.post(endpoint, payload);
  return data;
}

export async function actualizarEntidad(endpoint, id, payload) {
  const { data } = await apiClient.put(`${endpoint}/${id}`, payload);
  return data;
}

export async function cambiarEstadoEntidad(endpoint, id, activo) {
  const { data } = await apiClient.patch(`${endpoint}/${id}/estado`, { activo });
  return data;
}

export async function crearMedicoConUsuario(payload) {
  const usuario = await crearEntidad('/usuarios', {
    id_rol: Number(payload.id_rol),
    usuario: payload.usuario,
    password: payload.password,
    nombre_completo: payload.nombre_completo,
    correo: payload.correo || null,
    telefono: payload.telefono || null,
  });

  const medico = await crearEntidad('/catalogos/medicos', {
    id_usuario: usuario.IdUsuario,
    id_especialidad: Number(payload.id_especialidad),
    numero_colegiado: payload.numero_colegiado,
  });

  return { usuario, medico };
}
