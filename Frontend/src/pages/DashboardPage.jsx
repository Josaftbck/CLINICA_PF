import { Link } from 'react-router-dom';

import { useAuth } from '../context/AuthContext.jsx';
import { ROLE_LABELS } from '../routes/roleAccess.js';

const roleDashboard = {
  ADMIN: {
    title: 'Validación operativa',
    greeting: 'Vista rápida para validar una clínica en operación.',
    text: 'Revisa si las áreas críticas están cubiertas: agenda, sala de espera, atención médica, órdenes y reportes.',
    actions: [
      ['Validar ingreso', '/ingreso', 'bi-person-check-fill', 'Llegadas de pacientes'],
      ['Revisar agenda', '/citas', 'bi-calendar2-heart-fill', 'Citas pendientes, confirmadas y reprogramaciones'],
      ['Ver sala de espera', '/sala-espera', 'bi-people-fill', 'Cola, llamados y atención'],
      ['Ver reportes', '/reportes', 'bi-bar-chart-fill', 'Indicadores de atención y operación'],
    ],
    metrics: [
      ['Recepción', 'Flujo de pacientes y turnos', 'bi-people-fill'],
      ['Agenda', 'Citas del día y disponibilidad', 'bi-calendar-check-fill'],
      ['Atención médica', 'Consultas, órdenes y recetas', 'bi-heart-pulse-fill'],
      ['Reportes', 'Indicadores para dirección', 'bi-graph-up-arrow'],
    ],
    checks: ['Confirmar que la sala de espera avanza', 'Revisar citas que requieren seguimiento', 'Validar que órdenes y reportes estén disponibles'],
  },
  RECEPCION: {
    title: 'Tu trabajo de recepción',
    greeting: 'La agenda y la sala de espera están a la mano.',
    text: 'Registra llegadas, crea citas y entrega turnos sin perder de vista a los pacientes que esperan.',
    actions: [
      ['Abrir agenda', '/citas', 'bi-calendar2-heart-fill', 'Buscar o reservar citas'],
      ['Registrar ingreso', '/ingreso', 'bi-person-check-fill', 'Paciente que se presenta a consulta'],
      ['Ver sala', '/sala-espera', 'bi-people-fill', 'Seguimiento de espera'],
    ],
    metrics: [
      ['Llegadas', 'Pacientes registrados', 'bi-person-check-fill'],
      ['Agenda', 'Citas por confirmar', 'bi-calendar-check-fill'],
      ['Sala de espera', 'Turnos pendientes', 'bi-hourglass-split'],
      ['Prioridad', 'Casos preferenciales', 'bi-exclamation-diamond-fill'],
    ],
    checks: ['Confirmar pacientes que llegaron', 'Crear turno correcto por servicio', 'Avisar si un paciente lleva demasiado tiempo esperando'],
  },
  MEDICO: {
    title: 'Atención de pacientes',
    greeting: 'Tu consulta empieza desde los pacientes en espera.',
    text: 'Llama al siguiente paciente, registra la consulta y deja listas órdenes o recetas.',
    actions: [
      ['Ver pacientes', '/doctor?medicoId=1', 'bi-heart-pulse-fill', 'Personas listas para atención'],
      ['Abrir consulta', '/clinica', 'bi-clipboard2-pulse-fill', 'Notas, diagnóstico y seguimiento'],
    ],
    metrics: [
      ['Pacientes', 'Llamados y en atención', 'bi-person-heart'],
      ['Consulta', 'Historia clínica activa', 'bi-clipboard2-pulse-fill'],
      ['Órdenes', 'Solicitudes por completar', 'bi-clipboard2-check-fill'],
      ['Recetas', 'Indicaciones registradas', 'bi-capsule-pill'],
    ],
    checks: ['Atender pacientes llamados', 'Cerrar consultas completas', 'Registrar órdenes o recetas cuando aplique'],
  },
  SUPERVISOR: {
    title: 'Seguimiento de la operación',
    greeting: 'Podes ver cómo avanza la atención en la clínica.',
    text: 'Acompaña la sala de espera, revisa prioridades y detecta atrasos antes de que afecten al paciente.',
    actions: [
      ['Ver sala de espera', '/sala-espera', 'bi-person-lines-fill', 'Llegadas y pacientes en espera'],
      ['Revisar cola', '/sala-espera', 'bi-ticket-perforated-fill', 'Prioridades y llamados'],
      ['Consultar reportes', '/reportes', 'bi-bar-chart-fill', 'Tendencias del servicio'],
    ],
    metrics: [
      ['Sala', 'Pacientes esperando', 'bi-people-fill'],
      ['Turnos', 'Cola y prioridades', 'bi-ticket-perforated-fill'],
      ['Atención', 'Flujo por estación', 'bi-diagram-3-fill'],
      ['Alertas', 'Casos a revisar', 'bi-bell-fill'],
    ],
    checks: ['Revisar atrasos en sala', 'Asegurar atención de prioridades', 'Detectar estaciones sin avance'],
  },
  TECNICO: {
    title: 'Estudios y resultados',
    greeting: 'Tus órdenes pendientes están reunidas en un solo lugar.',
    text: 'Consulta solicitudes, actualiza avances y deja resultados listos para el médico.',
    actions: [
      ['Ver órdenes', '/tecnico', 'bi-clipboard2-check-fill', 'Pendientes, en proceso y finalizadas'],
    ],
    metrics: [
      ['Pendientes', 'Órdenes por iniciar', 'bi-inbox-fill'],
      ['Proceso', 'Estudios en avance', 'bi-arrow-repeat'],
      ['Resultados', 'Listos para médico', 'bi-check2-square'],
      ['Historial', 'Consultas anteriores', 'bi-clock-history'],
    ],
    checks: ['Tomar órdenes pendientes', 'Actualizar el avance del estudio', 'Marcar resultados finalizados'],
  },
  AUDITOR: {
    title: 'Revisión y trazabilidad',
    greeting: 'Tenes acceso de consulta para revisar actividad importante.',
    text: 'Consulta movimientos, cambios relevantes y reportes sin intervenir la atención del paciente.',
    actions: [
      ['Ver auditoría', '/auditoria', 'bi-shield-check', 'Actividad y cambios registrados'],
      ['Abrir reportes', '/reportes', 'bi-bar-chart-fill', 'Indicadores históricos'],
    ],
    metrics: [
      ['Actividad', 'Movimientos recientes', 'bi-activity'],
      ['Seguridad', 'Cambios sensibles', 'bi-shield-lock-fill'],
      ['Reportes', 'Indicadores históricos', 'bi-bar-chart-fill'],
      ['Trazabilidad', 'Usuarios y acciones', 'bi-list-check'],
    ],
    checks: ['Revisar actividad sensible', 'Contrastar reportes operativos', 'Documentar hallazgos si corresponde'],
  },
};

export function DashboardPage() {
  const { usuarioActual } = useAuth();
  const config = roleDashboard[usuarioActual?.rol] || roleDashboard.ADMIN;
  const displayName = usuarioActual?.nombre_completo || usuarioActual?.usuario || 'bienvenido';
  const firstName = displayName.split(' ')[0];

  return (
    <section className="dashboard-home">
      <div className="soft-card welcome-panel">
        <div>
          <p className="section-label">{config.title}</p>
          <h2>Hola, {firstName}</h2>
          <p>{config.greeting}</p>
        </div>
        <div className="welcome-badge">
          <i className="bi bi-heart-pulse-fill" />
          <span>{ROLE_LABELS[usuarioActual?.rol] || usuarioActual?.rol_nombre || usuarioActual?.rol}</span>
        </div>
      </div>

      <div className="operations-overview">
        {config.metrics.map(([label, detail, icon]) => (
          <article key={label} className="operation-metric">
            <i className={`bi ${icon}`} />
            <div>
              <strong>{label}</strong>
              <span>{detail}</span>
            </div>
          </article>
        ))}
      </div>

      <div className="dashboard-grid">
        <div className="soft-card dashboard-action-panel">
          <div>
            <p className="section-label">Acciones principales</p>
            <h3>Donde validar primero</h3>
            <p>{config.text}</p>
          </div>

          <div className="action-card-grid">
            {config.actions.map(([label, to, icon, description]) => (
              <Link key={to} className="home-action-card" to={to}>
                <span>
                  <i className={`bi ${icon}`} />
                </span>
                <strong>{label}</strong>
                <small>{description}</small>
              </Link>
            ))}
          </div>
        </div>

        <div className="soft-card today-panel">
          <div className="section-header">
            <div>
              <p className="section-label">Checklist operativo</p>
              <h3 className="card-title mb-1">Validaciones recomendadas</h3>
            </div>
          </div>
          <div className="workflow-list">
            {config.checks.map((item) => (
              <article key={item}>
                <i className="bi bi-check2-circle" />
                <span>{item}</span>
              </article>
            ))}
          </div>
        </div>

        <div className="soft-card account-panel">
          <p className="section-label">Sesión actual</p>
          <div className="account-summary">
            <span>
              <i className="bi bi-person-circle" />
            </span>
            <div>
              <strong>{displayName}</strong>
              <small>{usuarioActual?.correo || usuarioActual?.usuario}</small>
            </div>
          </div>
          <p>Perfil activo: {ROLE_LABELS[usuarioActual?.rol] || usuarioActual?.rol_nombre || usuarioActual?.rol}.</p>
        </div>
      </div>
    </section>
  );
}
