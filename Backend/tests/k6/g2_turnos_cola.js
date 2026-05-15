import http from 'k6/http';
import { check } from 'k6';
import exec from 'k6/execution';
import { Counter } from 'k6/metrics';

http.setResponseCallback(http.expectedStatuses({ min: 200, max: 299 }, 409));

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8000';
const API_PREFIX = __ENV.API_PREFIX || '/api';
const TOTAL_TURNOS = Number(__ENV.TOTAL_TURNOS || 500);
const VUS = Number(__ENV.VUS || 50);
const USERNAME = __ENV.API_USER || 'admin';
const PASSWORD = __ENV.API_PASSWORD || 'Admin123!';
const TOKEN = __ENV.API_TOKEN || '';

const ID_CITA = Number(__ENV.ID_CITA || 0);
const ID_SEDE = Number(__ENV.ID_SEDE || 0);
const ID_SERVICIO = Number(__ENV.ID_SERVICIO || 0);
const ID_PRIORIDAD = Number(__ENV.ID_PRIORIDAD || 0);
const ID_PACIENTE = Number(__ENV.ID_PACIENTE || 0);
const RUN_ID = __ENV.RUN_ID || String(Date.now());

export const turnosGenerados = new Counter('turnos_generados_200');
export const ticketsDuplicados = new Counter('tickets_duplicados_409');
export const turnosInesperados = new Counter('turnos_respuestas_inesperadas');

export const options = {
  scenarios: {
    g2_generar_ticket_misma_cita: {
      executor: 'shared-iterations',
      vus: VUS,
      iterations: TOTAL_TURNOS,
      maxDuration: __ENV.MAX_DURATION || '2m',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.05'],
    turnos_respuestas_inesperadas: ['count==0'],
    turnos_generados_200: ['count==1'],
    tickets_duplicados_409: [`count==${TOTAL_TURNOS - 1}`],
  },
};

function requireNumber(name, value) {
  if (!Number.isFinite(value) || value <= 0) {
    throw new Error(`${name} debe enviarse como variable de entorno y ser mayor que 0`);
  }
}

function uuidFor(iteration) {
  const n = Number(RUN_ID.replace(/\D/g, '').slice(-8) || 0) * 1000000 + iteration;
  const tail = n.toString(16).padStart(12, '0').slice(-12);
  return `00000000-0000-4000-8000-${tail}`;
}

function buildPayload(iteration) {
  return {
    numero_turno: `G2-${RUN_ID}-${String(iteration).padStart(4, '0')}`,
    id_cita: ID_CITA,
    id_paciente: ID_PACIENTE,
    id_sede: ID_SEDE,
    id_servicio: ID_SERVICIO,
    id_estacion: null,
    id_prioridad: ID_PRIORIDAD,
    idempotency_key: uuidFor(iteration),
  };
}

export function setup() {
  requireNumber('ID_CITA', ID_CITA);
  requireNumber('ID_PACIENTE', ID_PACIENTE);
  requireNumber('ID_SEDE', ID_SEDE);
  requireNumber('ID_SERVICIO', ID_SERVICIO);
  requireNumber('ID_PRIORIDAD', ID_PRIORIDAD);

  if (TOKEN) {
    return { token: TOKEN };
  }

  const loginRes = http.post(
    `${BASE_URL}${API_PREFIX}/auth/login`,
    JSON.stringify({ usuario: USERNAME, password: PASSWORD }),
    { headers: { 'Content-Type': 'application/json' } },
  );

  check(loginRes, {
    'login responde 200': (r) => r.status === 200,
    'login devuelve access_token': (r) => Boolean(r.json('access_token')),
  });

  if (loginRes.status !== 200 || !loginRes.json('access_token')) {
    throw new Error(`No se pudo iniciar sesion para G2. status=${loginRes.status} body=${loginRes.body}`);
  }

  return { token: loginRes.json('access_token') };
}

export default function (data) {
  const iteration = exec.scenario.iterationInTest;
  const res = http.post(
    `${BASE_URL}${API_PREFIX}/tickets/generar`,
    JSON.stringify(buildPayload(iteration)),
    {
      headers: {
        Authorization: `Bearer ${data.token}`,
        'Content-Type': 'application/json',
      },
      tags: { gate: 'G2', modulo: 'turnos' },
    },
  );

  const isOk = res.status === 200;
  const isDuplicado = res.status === 409 && ['TICKET_DUPLICADO', 'TURNO_DUPLICADO'].includes(res.json('detail'));

  if (isOk) {
    turnosGenerados.add(1);
  } else if (isDuplicado) {
    ticketsDuplicados.add(1);
  } else {
    turnosInesperados.add(1);
    if (iteration < 10) {
      console.error(`Respuesta inesperada iter=${iteration} status=${res.status} body=${res.body}`);
    }
  }

  check(res, {
    'respuesta esperada para G2': () => isOk || isDuplicado,
  });
}

export function handleSummary(data) {
  const ok = data.metrics.turnos_generados_200?.values?.count || 0;
  const duplicados = data.metrics.tickets_duplicados_409?.values?.count || 0;
  const unexpected = data.metrics.turnos_respuestas_inesperadas?.values?.count || 0;

  return {
    stdout: [
      '',
      'Gate G2 - ticket duplicado para la misma cita',
      `Solicitudes esperadas: ${TOTAL_TURNOS}`,
      `HTTP 200 ticket generado: ${ok}`,
      `HTTP 409 TICKET_DUPLICADO: ${duplicados}`,
      `Respuestas inesperadas: ${unexpected}`,
      `Total controlado: ${ok + duplicados}`,
      '',
    ].join('\n'),
  };
}
