import { apiClient } from '../../../services/apiClient.js';

export async function listarOrdenes(params = {}) {
  const { data } = await apiClient.get('/ordenes', { params });
  return data;
}

export async function actualizarOrden(ordenId, payload) {
  const { data } = await apiClient.post(`/ordenes/${ordenId}/estado`, payload);
  return data;
}
