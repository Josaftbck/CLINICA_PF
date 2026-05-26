import { apiClient } from '../../../services/apiClient.js';

export async function crearPaciente(payload) {
  const { data } = await apiClient.post('/pacientes', payload);
  return data;
}
