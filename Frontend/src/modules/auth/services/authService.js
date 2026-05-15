import { apiClient } from '../../../services/apiClient.js';

export async function login({ usuario, password }) {
  const { data } = await apiClient.post('/auth/login', { usuario, password });
  return data;
}

export async function getCurrentUser() {
  const { data } = await apiClient.get('/auth/me');
  return data;
}
