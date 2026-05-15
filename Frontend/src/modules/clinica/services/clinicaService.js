import { apiClient } from '../../../services/apiClient.js';

export async function listarMedicos() {
  const { data } = await apiClient.get('/catalogos/medicos');
  return data;
}

export async function listarDiagnosticos() {
  const { data } = await apiClient.get('/catalogos/diagnosticos');
  return data;
}

export async function listarMedicamentos() {
  const { data } = await apiClient.get('/catalogos/medicamentos');
  return data;
}

export async function listarTiposOrden() {
  const { data } = await apiClient.get('/catalogos/tipos-orden');
  return data;
}

export async function abrirConsulta(payload) {
  const { data } = await apiClient.post('/consultas/abrir', payload);
  return data;
}

export async function agregarSignosVitales(consultaId, payload) {
  const { data } = await apiClient.post(`/consultas/${consultaId}/signos-vitales`, payload);
  return data;
}

export async function agregarDiagnostico(consultaId, payload) {
  const { data } = await apiClient.post(`/consultas/${consultaId}/diagnosticos`, payload);
  return data;
}

export async function cerrarConsulta(consultaId, payload = {}) {
  const { data } = await apiClient.post(`/consultas/${consultaId}/cerrar`, payload);
  return data;
}

export async function agregarCorreccion(consultaId, payload) {
  const { data } = await apiClient.post(`/consultas/${consultaId}/correcciones`, payload);
  return data;
}

export async function crearReceta(payload) {
  const { data } = await apiClient.post('/recetas', payload);
  return data;
}

export async function agregarDetalleReceta(recetaId, payload) {
  const { data } = await apiClient.post(`/recetas/${recetaId}/detalle`, payload);
  return data;
}

export async function crearOrden(payload) {
  const { data } = await apiClient.post('/ordenes', payload);
  return data;
}

export async function cambiarEstadoOrden(ordenId, payload) {
  const { data } = await apiClient.post(`/ordenes/${ordenId}/estado`, payload);
  return data;
}

export async function listarAuditoria(params = {}) {
  const { data } = await apiClient.get('/auditoria', { params });
  return data;
}
