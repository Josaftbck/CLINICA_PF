import { useEffect, useMemo, useState } from 'react';

import {
  obtenerDemandaBi,
  obtenerDiagnosticosBi,
  obtenerEsperaBi,
  obtenerMedicamentosBi,
  obtenerResumenBi,
} from '../services/reportesService.js';

const summaryLabels = {
  CitasRegistradas: 'Citas registradas',
  AtencionesRegistradas: 'Atenciones registradas',
  CitasNoAsistidas: 'Citas no asistidas',
  EsperaPromedioMin: 'Espera promedio',
};

function formatValue(key, value) {
  if (value === null || value === undefined) return 'Sin datos';
  if (key === 'EsperaPromedioMin') return `${Number(value).toFixed(1)} min`;
  return value;
}

function ReportTable({ columns, emptyText, rows, title }) {
  return (
    <section className="report-panel">
      <div className="section-header">
        <div>
          <h3 className="card-title mb-1">{title}</h3>
          <p>{rows.length ? `${rows.length} resultado(s)` : emptyText}</p>
        </div>
      </div>
      {rows.length ? (
        <div className="report-table-wrap">
          <table className="report-table">
            <thead>
              <tr>{columns.map((column) => <th key={column.key}>{column.label}</th>)}</tr>
            </thead>
            <tbody>
              {rows.map((row, index) => (
                <tr key={`${title}-${index}`}>
                  {columns.map((column) => <td key={column.key}>{row[column.key] ?? 'Sin dato'}</td>)}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : null}
    </section>
  );
}

export function ReportesPage() {
  const [resumen, setResumen] = useState({});
  const [espera, setEspera] = useState([]);
  const [demanda, setDemanda] = useState([]);
  const [diagnosticos, setDiagnosticos] = useState([]);
  const [medicamentos, setMedicamentos] = useState([]);
  const [loading, setLoading] = useState(false);
  const [mensaje, setMensaje] = useState('');

  const hasHistoricalData = useMemo(
    () => espera.length || demanda.length || diagnosticos.length || medicamentos.length,
    [demanda.length, diagnosticos.length, espera.length, medicamentos.length],
  );

  async function cargarReportes() {
    setLoading(true);
    setMensaje('');
    try {
      const [resumenData, esperaData, demandaData, diagnosticosData, medicamentosData] = await Promise.all([
        obtenerResumenBi(),
        obtenerEsperaBi(),
        obtenerDemandaBi(),
        obtenerDiagnosticosBi(),
        obtenerMedicamentosBi(),
      ]);
      setResumen(resumenData);
      setEspera(esperaData);
      setDemanda(demandaData);
      setDiagnosticos(diagnosticosData);
      setMedicamentos(medicamentosData);
    } catch {
      setMensaje('No se pudieron cargar los reportes.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    cargarReportes();
  }, []);

  return (
    <div className="citas-page">
      <div className="page-heading">
        <div>
          <p className="section-label">Reportes</p>
          <h2>Indicadores de operación</h2>
          <p>Información histórica para revisar atención, demanda, ausencias, diagnósticos y medicamentos.</p>
        </div>
        <button className="btn btn-light rounded-pill fw-semibold" type="button" onClick={cargarReportes} disabled={loading}>
          <i className="bi bi-arrow-clockwise me-2" />
          Actualizar
        </button>
      </div>

      {mensaje ? <div className="alert alert-danger rounded-4">{mensaje}</div> : null}
      {!hasHistoricalData ? (
        <div className="alert alert-info rounded-4">
          Los reportes históricos aparecerán cuando el proceso de análisis tenga datos cargados.
        </div>
      ) : null}

      <div className="row g-3 mb-4">
        {Object.entries(summaryLabels).map(([key, label]) => (
          <div className="col-12 col-md-3" key={key}>
            <div className="stat-card">
              <i className="bi bi-graph-up-arrow" />
              <span>{label}</span>
              <strong>{formatValue(key, resumen[key])}</strong>
            </div>
          </div>
        ))}
      </div>

      <div className="reports-grid">
        <ReportTable
          columns={[
            { key: 'Fecha', label: 'Fecha' },
            { key: 'Hora', label: 'Hora' },
            { key: 'Sede', label: 'Sede' },
            { key: 'EsperaPromedioMin', label: 'Espera prom.' },
          ]}
          emptyText="Sin tiempos de espera cargados."
          rows={espera}
          title="Tiempo promedio de espera"
        />
        <ReportTable
          columns={[
            { key: 'Fecha', label: 'Fecha' },
            { key: 'Sede', label: 'Sede' },
            { key: 'Servicio', label: 'Servicio' },
            { key: 'CitasSolicitadas', label: 'Solicitadas' },
            { key: 'Atenciones', label: 'Atendidas' },
          ]}
          emptyText="Sin demanda cargada."
          rows={demanda}
          title="Demanda vs atenciones"
        />
        <ReportTable
          columns={[
            { key: 'Anio', label: 'Año' },
            { key: 'Mes', label: 'Mes' },
            { key: 'Diagnostico', label: 'Diagnóstico' },
            { key: 'Cantidad', label: 'Cantidad' },
          ]}
          emptyText="Sin diagnósticos cargados."
          rows={diagnosticos}
          title="Diagnósticos frecuentes"
        />
        <ReportTable
          columns={[
            { key: 'Anio', label: 'Año' },
            { key: 'Mes', label: 'Mes' },
            { key: 'Especialidad', label: 'Especialidad' },
            { key: 'Medicamento', label: 'Medicamento' },
            { key: 'Cantidad', label: 'Cantidad' },
          ]}
          emptyText="Sin medicamentos cargados."
          rows={medicamentos}
          title="Medicamentos más usados"
        />
      </div>
    </div>
  );
}
