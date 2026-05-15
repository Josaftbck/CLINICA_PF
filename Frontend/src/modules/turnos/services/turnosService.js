import { apiClient } from '../../../services/apiClient.js';

export async function listarPrioridadesTurno() {
  const { data } = await apiClient.get('/tickets/prioridades');
  return data;
}

export async function listarTurnos(params = {}) {
  const { data } = await apiClient.get('/tickets', { params });
  return data;
}

export async function generarTurno(payload) {
  const { data } = await apiClient.post('/tickets/generar', payload);
  return data;
}

export async function llamarSiguienteTurno(payload) {
  const { data } = await apiClient.post('/tickets/siguiente', payload);
  return data;
}

export async function finalizarTurno(turnoId, payload) {
  const { data } = await apiClient.post(`/tickets/${turnoId}/finalizar`, payload);
  return data;
}

export async function obtenerPantallaCola(params = {}) {
  const { data } = await apiClient.get('/pantalla/cola', { params });
  return data;
}
