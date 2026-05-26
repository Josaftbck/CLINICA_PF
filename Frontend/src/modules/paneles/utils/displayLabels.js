export function connectionLabel(status) {
  const labels = {
    conectado: 'En línea',
    conectando: 'Conectando',
    reconectando: 'Actualizando',
    desconectado: 'Sin conexión',
    error: 'Sin conexión',
  };
  return labels[status] || 'Sin conexión';
}

export function eventLabel(type) {
  const labels = {
    conexion_establecida: 'Pantalla conectada',
    cola_actualizada: 'Lista actualizada',
    turno_generado: 'Turno creado',
    turno_llamado: 'Paciente llamado',
    turno_finalizado: 'Atención finalizada',
    cita_creada: 'Cita creada',
    cita_confirmada: 'Cita confirmada',
    cita_cancelada: 'Cita cancelada',
    cita_reprogramada: 'Cita reprogramada',
    consulta_abierta: 'Consulta iniciada',
    consulta_cerrada: 'Consulta cerrada',
    receta_creada: 'Receta creada',
    orden_creada: 'Orden médica creada',
    orden_estado_actualizado: 'Orden actualizada',
    actualizacion_recibida: 'Información actualizada',
  };
  return labels[type] || 'Actividad registrada';
}

export function metricLabel(key) {
  const labels = {
    PacientesActivos: 'Pacientes activos',
    CitasHoy: 'Citas de hoy',
    TurnosHoy: 'Turnos de hoy',
    ConsultasHoy: 'Consultas de hoy',
  };
  return labels[key] || key;
}
