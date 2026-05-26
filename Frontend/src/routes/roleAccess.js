export const ROLE_LABELS = {
  ADMIN: 'Administrador',
  RECEPCION: 'Recepción',
  MEDICO: 'Médico',
  SUPERVISOR: 'Supervisor',
  TECNICO: 'Técnico',
  AUDITOR: 'Auditor',
};

export const ROLE_HOME = {
  ADMIN: '/dashboard',
  RECEPCION: '/ingreso',
  MEDICO: '/doctor?medicoId=1',
  SUPERVISOR: '/sala-espera',
  TECNICO: '/tecnico',
  AUDITOR: '/auditoria',
};

export const ROUTE_ROLES = {
  '/dashboard': ['ADMIN', 'RECEPCION', 'MEDICO', 'SUPERVISOR', 'TECNICO', 'AUDITOR'],
  '/citas': ['ADMIN', 'RECEPCION'],
  '/ingreso': ['ADMIN', 'RECEPCION'],
  '/sala-espera': ['ADMIN', 'RECEPCION', 'SUPERVISOR'],
  '/turnos': ['ADMIN', 'RECEPCION', 'SUPERVISOR'],
  '/clinica': ['ADMIN', 'MEDICO'],
  '/recepcion': ['ADMIN', 'RECEPCION', 'SUPERVISOR'],
  '/doctor': ['ADMIN', 'MEDICO'],
  '/admin': ['ADMIN'],
  '/estacion/:estacionId': ['ADMIN', 'RECEPCION', 'SUPERVISOR'],
  '/tecnico': ['ADMIN', 'TECNICO'],
  '/auditoria': ['ADMIN', 'AUDITOR'],
  '/reportes': ['ADMIN', 'SUPERVISOR', 'AUDITOR'],
};

export const NAV_ITEMS = [
  {
    to: '/dashboard',
    label: 'Inicio',
    icon: 'bi-grid-1x2-fill',
    roles: ROUTE_ROLES['/dashboard'],
  },
  {
    to: '/citas',
    label: 'Agenda',
    icon: 'bi-calendar2-heart-fill',
    roles: ROUTE_ROLES['/citas'],
  },
  {
    to: '/ingreso',
    label: 'Ingreso',
    icon: 'bi-person-check-fill',
    roles: ROUTE_ROLES['/ingreso'],
  },
  {
    to: '/sala-espera',
    label: 'Sala de espera',
    icon: 'bi-ticket-perforated-fill',
    roles: ROUTE_ROLES['/sala-espera'],
  },
  {
    to: '/doctor?medicoId=1',
    label: 'Consulta',
    icon: 'bi-heart-pulse-fill',
    roles: ROUTE_ROLES['/doctor'],
  },
  {
    to: '/tecnico',
    label: 'Órdenes',
    icon: 'bi-clipboard2-check-fill',
    roles: ROUTE_ROLES['/tecnico'],
  },
  {
    to: '/reportes',
    label: 'Reportes',
    icon: 'bi-bar-chart-fill',
    roles: ROUTE_ROLES['/reportes'],
  },
  {
    to: '/auditoria',
    label: 'Auditoría',
    icon: 'bi-shield-check',
    roles: ROUTE_ROLES['/auditoria'],
  },
  {
    to: '/admin',
    label: 'Administración',
    icon: 'bi-speedometer2',
    roles: ROUTE_ROLES['/admin'],
  },
];

export function canAccess(userRole, allowedRoles = []) {
  if (!userRole) return false;
  if (userRole === 'ADMIN') return true;
  return allowedRoles.includes(userRole);
}

export function getHomePathForRole(role) {
  return ROLE_HOME[role] || '/dashboard';
}
