import { apiClient } from '../../../services/apiClient.js';

export async function listarCitas(params = {}) {
  const { data } = await apiClient.get('/citas', { params });
  return data;
}

export async function obtenerCita(citaId) {
  const { data } = await apiClient.get(`/citas/${citaId}`);
  return data;
}

export async function listarPacientesParaCitas() {
  const { data } = await apiClient.get('/citas/pacientes');
  return data;
}

export async function listarSlotsDisponibles(params = {}) {
  const { data } = await apiClient.get('/agenda/slots-disponibles', { params });
  return data;
}

export async function reservarCita(payload) {
  const { data } = await apiClient.post('/reservar/cita', payload);
  return data;
}

export async function confirmarCita(citaId, payload = {}) {
  const { data } = await apiClient.post(`/reservar/cita/${citaId}/confirmar`, payload);
  return data;
}

export async function cancelarCita(citaId, payload) {
  const { data } = await apiClient.post(`/reservar/cita/${citaId}/cancelar`, payload);
  return data;
}

export async function reprogramarCita(citaId, payload) {
  const { data } = await apiClient.post(`/reservar/cita/${citaId}/reprogramar`, payload);
  return data;
}
