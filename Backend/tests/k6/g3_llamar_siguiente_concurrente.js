import http from 'k6/http';
import { check } from 'k6';
import { Counter } from 'k6/metrics';

http.setResponseCallback(http.expectedStatuses({ min: 200, max: 299 }, 409));

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8000';
const API_PREFIX = __ENV.API_PREFIX || '/api';
const TOTAL_LLAMADAS = Number(__ENV.TOTAL_LLAMADAS || 200);
const VUS = Number(__ENV.VUS || 200);
const USERNAME = __ENV.API_USER || 'admin';
const PASSWORD = __ENV.API_PASSWORD || 'Admin123!';
const TOKEN = __ENV.API_TOKEN || '';

const ID_SEDE = Number(__ENV.ID_SEDE || 0);
const ID_SERVICIO = Number(__ENV.ID_SERVICIO || 0);
const ID_ESTACION = __ENV.ID_ESTACION ? Number(__ENV.ID_ESTACION) : null;

export const llamadosOk = new Counter('turnos_siguiente_200');
export const llamadasBloqueadas = new Counter('turnos_siguiente_409_controlado');
export const llamadasInesperadas = new Counter('turnos_siguiente_respuestas_inesperadas');

export const options = {
  scenarios: {
    g3_llamar_siguiente_concurrente: {
      executor: 'shared-iterations',
      vus: VUS,
      iterations: TOTAL_LLAMADAS,
      maxDuration: __ENV.MAX_DURATION || '2m',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.05'],
    turnos_siguiente_respuestas_inesperadas: ['count==0'],
    turnos_siguiente_200: ['count==1'],
    turnos_siguiente_409_controlado: [`count==${TOTAL_LLAMADAS - 1}`],
  },
};

function requireNumber(name, value) {
  if (!Number.isFinite(value) || value <= 0) {
    throw new Error(`${name} debe enviarse como variable de entorno y ser mayor que 0`);
  }
}

function payload() {
  return {
    id_sede: ID_SEDE,
    id_servicio: ID_SERVICIO,
    id_estacion: ID_ESTACION,
  };
}

export function setup() {
  requireNumber('ID_SEDE', ID_SEDE);
  requireNumber('ID_SERVICIO', ID_SERVICIO);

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
    throw new Error(`No se pudo iniciar sesion para G3. status=${loginRes.status} body=${loginRes.body}`);
  }

  return { token: loginRes.json('access_token') };
}

export default function (data) {
  const res = http.post(
    `${BASE_URL}${API_PREFIX}/tickets/siguiente`,
    JSON.stringify(payload()),
    {
      headers: {
        Authorization: `Bearer ${data.token}`,
        'Content-Type': 'application/json',
      },
      tags: { gate: 'G3', modulo: 'turnos' },
    },
  );

  const detail = res.json('detail');
  const isOk = res.status === 200;
  const isBloqueado = res.status === 409
    && ['TURNO_EN_ATENCION_EXISTENTE', 'TURNO_YA_TOMADO'].includes(detail);

  if (isOk) {
    llamadosOk.add(1);
  } else if (isBloqueado) {
    llamadasBloqueadas.add(1);
  } else {
    llamadasInesperadas.add(1);
  }

  check(res, {
    'respuesta esperada para G3': () => isOk || isBloqueado,
    'llamado devuelve turno valido': () => !isOk || Boolean(res.json('id_turno')),
  });
}

export function handleSummary(data) {
  const ok = data.metrics.turnos_siguiente_200?.values?.count || 0;
  const bloqueadas = data.metrics.turnos_siguiente_409_controlado?.values?.count || 0;
  const unexpected = data.metrics.turnos_siguiente_respuestas_inesperadas?.values?.count || 0;

  return {
    stdout: [
      '',
      'Gate G3 - llamado concurrente de siguiente turno',
      `Llamadas esperadas: ${TOTAL_LLAMADAS}`,
      `HTTP 200 llamado correcto: ${ok}`,
      `HTTP 409 controlado: ${bloqueadas}`,
      `Respuestas inesperadas: ${unexpected}`,
      `Total controlado: ${ok + bloqueadas}`,
      '',
    ].join('\n'),
  };
}
