const messages = {
  SIN_CUPO: 'No hay cupo disponible para el slot seleccionado.',
  SLOT_NO_EXISTE: 'El slot seleccionado no existe o no está disponible.',
  CITA_NO_EXISTE: 'La cita indicada no existe.',
  IDEMPOTENCY_KEY_DUPLICADA: 'La solicitud ya fue procesada previamente.',
  ESTADO_INVALIDO_PARA_CONFIRMAR: 'La cita no está en un estado válido para confirmar.',
  ESTADO_INVALIDO_PARA_CANCELAR: 'La cita no está en un estado válido para cancelar.',
  ESTADO_INVALIDO_PARA_REPROGRAMAR: 'La cita no está en un estado válido para reprogramar.',
  VENTANA_REPROGRAMACION_CERRADA: 'La ventana para reprogramar esta cita ya cerró.',
  MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD: 'El paciente alcanzó el máximo de citas activas por especialidad.',
};

export function getCitaErrorMessage(error) {
  const status = error.response?.status;
  const detail = error.response?.data?.detail;

  if (detail && messages[detail]) {
    return messages[detail];
  }

  if (status === 401) {
    return 'Tu sesión expiró o no es válida. Inicia sesión nuevamente.';
  }

  if (status === 404) {
    return 'No se encontró el recurso solicitado.';
  }

  if (status === 409) {
    return 'La operación no se puede completar por una regla de negocio.';
  }

  if (status === 422) {
    return 'Revisa los campos enviados. Hay datos inválidos o incompletos.';
  }

  return 'No se pudo completar la operación. Verifica la conexión e inténtalo de nuevo.';
}
