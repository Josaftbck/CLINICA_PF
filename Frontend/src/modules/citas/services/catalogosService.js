import { apiClient } from '../../../services/apiClient.js';

export async function listarSedes() {
  const { data } = await apiClient.get('/catalogos/sedes');
  return data;
}

export async function listarEspecialidades() {
  const { data } = await apiClient.get('/catalogos/especialidades');
  return data;
}

export async function listarServicios(params = {}) {
  const { data } = await apiClient.get('/catalogos/servicios', { params });
  return data;
}
