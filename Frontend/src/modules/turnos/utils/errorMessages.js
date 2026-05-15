const messages = {
  TICKET_DUPLICADO: 'La cita ya tiene un ticket activo.',
  TURNO_DUPLICADO: 'La cita ya tiene un turno activo.',
  IDEMPOTENCY_KEY_DUPLICADA: 'La solicitud ya fue procesada previamente.',
  NUMERO_TURNO_DUPLICADO: 'El número de turno ya existe.',
  CITA_NO_EXISTE: 'La cita indicada no existe.',
  CITA_NO_CONFIRMADA: 'Solo se puede generar ticket desde una cita confirmada.',
  CITA_NO_COINCIDE_CON_TURNO: 'La cita no coincide con el paciente, sede o servicio del turno.',
  PRIORIDAD_NO_VALIDA: 'La prioridad seleccionada no es válida.',
  TURNO_ESPECIAL_REQUIERE_AUTORIZACION: 'El turno especial requiere autorización de supervisor y motivo.',
  CUOTA_ESPECIAL_AGOTADA: 'La cuota diaria de turnos especiales está agotada.',
  TURNO_EN_ATENCION_EXISTENTE: 'Ya hay un paciente llamado o en atención para este servicio.',
  TURNO_YA_TOMADO: 'Ese turno ya fue tomado. Actualiza la lista e intenta de nuevo.',
  TURNO_NO_EXISTE: 'El turno indicado no existe.',
  ESTADO_INVALIDO_PARA_FINALIZAR: 'El turno no está en un estado válido para esta operación.',
  COLA_SIN_TURNOS: 'No hay pacientes pendientes para llamar.',
};

export function getTurnoErrorMessage(error) {
  const status = error.response?.status;
  const detail = error.response?.data?.detail;

  if (detail && messages[detail]) {
    return messages[detail];
  }

  if (status === 401) {
    return 'Tu sesión expiró o no es válida. Inicia sesión nuevamente.';
  }

  if (status === 404) {
    return 'No se encontró información para esta lista.';
  }

  if (status === 409) {
    return 'La operación no se puede completar por una regla de negocio.';
  }

  if (status === 422) {
    return 'Revisa los campos enviados. Hay datos inválidos o incompletos.';
  }

  return 'No se pudo completar la operación. Verifica la conexión e inténtalo de nuevo.';
}
