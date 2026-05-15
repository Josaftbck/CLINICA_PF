import http from 'k6/http';
import { check } from 'k6';
import exec from 'k6/execution';
import { Counter, Rate } from 'k6/metrics';

http.setResponseCallback(http.expectedStatuses({ min: 200, max: 299 }, 409));

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8000';
const API_PREFIX = __ENV.API_PREFIX || '/api';
const TOTAL_RESERVAS = Number(__ENV.TOTAL_RESERVAS || 1000);
const VUS = Number(__ENV.VUS || 100);
const USERNAME = __ENV.API_USER || 'admin';
const PASSWORD = __ENV.API_PASSWORD || 'Admin123!';
const TOKEN = __ENV.API_TOKEN || '';

const ID_SLOT = Number(__ENV.ID_SLOT || 0);
const ID_SEDE = Number(__ENV.ID_SEDE || 0);
const ID_SERVICIO = Number(__ENV.ID_SERVICIO || 0);
const ID_ESPECIALIDAD = Number(__ENV.ID_ESPECIALIDAD || 0);
const ID_MEDICO = __ENV.ID_MEDICO ? Number(__ENV.ID_MEDICO) : null;
const ID_PACIENTE_BASE = Number(__ENV.ID_PACIENTE_BASE || 1);
const PACIENTE_IDS = (__ENV.PACIENTE_IDS || '')
  .split(',')
  .map((value) => Number(value.trim()))
  .filter((value) => Number.isFinite(value) && value > 0);
const RUN_ID = __ENV.RUN_ID || String(Date.now());

export const exitosas = new Counter('reservas_exitosas_200');
export const sinCupo = new Counter('reservas_sin_cupo_409');
export const inesperadas = new Counter('reservas_respuestas_inesperadas');
export const status401 = new Counter('reservas_status_401');
export const status404 = new Counter('reservas_status_404');
export const status409Otro = new Counter('reservas_status_409_otro');
export const status422 = new Counter('reservas_status_422');
export const status500 = new Counter('reservas_status_500');
export const statusOtro = new Counter('reservas_status_otro');
export const sinCupoCorrecto = new Rate('reservas_409_sin_cupo_correcto');

export const options = {
  scenarios: {
    g1_mismo_slot: {
      executor: 'shared-iterations',
      vus: VUS,
      iterations: TOTAL_RESERVAS,
      maxDuration: __ENV.MAX_DURATION || '2m',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.05'],
    reservas_respuestas_inesperadas: ['count==0'],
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
    codigo_cita: `G1-${RUN_ID}-${String(iteration).padStart(4, '0')}`,
    id_paciente: PACIENTE_IDS.length ? PACIENTE_IDS[iteration] : ID_PACIENTE_BASE + iteration,
    id_sede: ID_SEDE,
    id_servicio: ID_SERVICIO,
    id_especialidad: ID_ESPECIALIDAD,
    id_medico: ID_MEDICO,
    id_slot: ID_SLOT,
    canal: 'G1_K6',
    idempotency_key: uuidFor(iteration),
  };
}

export function setup() {
  requireNumber('ID_SLOT', ID_SLOT);
  requireNumber('ID_SEDE', ID_SEDE);
  requireNumber('ID_SERVICIO', ID_SERVICIO);
  requireNumber('ID_ESPECIALIDAD', ID_ESPECIALIDAD);
  if (PACIENTE_IDS.length && PACIENTE_IDS.length < TOTAL_RESERVAS) {
    throw new Error(`PACIENTE_IDS debe contener al menos ${TOTAL_RESERVAS} ids`);
  }
  if (!PACIENTE_IDS.length) {
    requireNumber('ID_PACIENTE_BASE', ID_PACIENTE_BASE);
  }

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
    throw new Error(`No se pudo iniciar sesion para G1. status=${loginRes.status} body=${loginRes.body}`);
  }

  return { token: loginRes.json('access_token') };
}

export default function (data) {
  const iteration = exec.scenario.iterationInTest;
  const res = http.post(
    `${BASE_URL}${API_PREFIX}/reservar/cita`,
    JSON.stringify(buildPayload(iteration)),
    {
      headers: {
        Authorization: `Bearer ${data.token}`,
        'Content-Type': 'application/json',
      },
      tags: { gate: 'G1', slot: String(ID_SLOT) },
    },
  );

  const isOk = res.status === 200;
  const isSinCupo = res.status === 409 && res.json('detail') === 'SIN_CUPO';

  if (isOk) {
    exitosas.add(1);
  } else if (isSinCupo) {
    sinCupo.add(1);
  } else {
    inesperadas.add(1);
    if (res.status === 401) {
      status401.add(1);
    } else if (res.status === 404) {
      status404.add(1);
    } else if (res.status === 409) {
      status409Otro.add(1);
    } else if (res.status === 422) {
      status422.add(1);
    } else if (res.status >= 500) {
      status500.add(1);
    } else {
      statusOtro.add(1);
    }

    if (iteration < 10) {
      console.error(`Respuesta inesperada iter=${iteration} status=${res.status} body=${res.body}`);
    }
  }

  sinCupoCorrecto.add(res.status !== 409 || isSinCupo);

  check(res, {
    'respuesta esperada para G1': () => isOk || isSinCupo,
    '409 usa SIN_CUPO': () => res.status !== 409 || isSinCupo,
  });
}

export function handleSummary(data) {
  const ok = data.metrics.reservas_exitosas_200?.values?.count || 0;
  const conflicts = data.metrics.reservas_sin_cupo_409?.values?.count || 0;
  const unexpected = data.metrics.reservas_respuestas_inesperadas?.values?.count || 0;
  const s401 = data.metrics.reservas_status_401?.values?.count || 0;
  const s404 = data.metrics.reservas_status_404?.values?.count || 0;
  const s409Otro = data.metrics.reservas_status_409_otro?.values?.count || 0;
  const s422 = data.metrics.reservas_status_422?.values?.count || 0;
  const s500 = data.metrics.reservas_status_500?.values?.count || 0;
  const sOtro = data.metrics.reservas_status_otro?.values?.count || 0;

  return {
    stdout: [
      '',
      'Gate G1 - reservas al mismo slot',
      `Reservas esperadas: ${TOTAL_RESERVAS}`,
      `HTTP 200 creadas: ${ok}`,
      `HTTP 409 SIN_CUPO: ${conflicts}`,
      `Respuestas inesperadas: ${unexpected}`,
      `  401: ${s401}`,
      `  404: ${s404}`,
      `  409 no SIN_CUPO: ${s409Otro}`,
      `  422: ${s422}`,
      `  5xx: ${s500}`,
      `  otro: ${sOtro}`,
      `Total controlado: ${ok + conflicts}`,
      '',
    ].join('\n'),
  };
}
