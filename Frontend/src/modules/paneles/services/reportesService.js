import { apiClient } from '../../../services/apiClient.js';

export async function obtenerResumenBi() {
  const { data } = await apiClient.get('/bi/resumen');
  return data;
}

export async function obtenerEsperaBi() {
  const { data } = await apiClient.get('/bi/espera');
  return data;
}

export async function obtenerDemandaBi() {
  const { data } = await apiClient.get('/bi/demanda');
  return data;
}

export async function obtenerDiagnosticosBi() {
  const { data } = await apiClient.get('/bi/diagnosticos');
  return data;
}

export async function obtenerMedicamentosBi() {
  const { data } = await apiClient.get('/bi/medicamentos');
  return data;
}
