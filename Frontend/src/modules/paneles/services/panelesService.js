import { apiClient } from '../../../services/apiClient.js';

export async function obtenerPanelPantalla(params) {
  const { data } = await apiClient.get('/paneles/pantalla', { params });
  return data;
}

export async function obtenerPanelRecepcion(params) {
  const { data } = await apiClient.get('/paneles/recepcion', { params });
  return data;
}

export async function obtenerPanelDoctor(params) {
  const { data } = await apiClient.get('/paneles/doctor', { params });
  return data;
}

export async function obtenerPanelAdmin() {
  const { data } = await apiClient.get('/paneles/admin');
  return data;
}
