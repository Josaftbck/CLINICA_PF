#!/usr/bin/env bash
set -euo pipefail

SQLCMD="/opt/mssql-tools18/bin/sqlcmd"
SERVER="${DB_HOST:-sqlserver}"
USER="${DB_USER:-sa}"
PASSWORD="${DB_PASSWORD:-Clinica_2026_Sql!}"

echo "Esperando SQL Server en ${SERVER}..."
for attempt in {1..60}; do
  if "${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -Q "SELECT 1" >/dev/null 2>&1; then
    break
  fi

  if [ "${attempt}" -eq 60 ]; then
    echo "SQL Server no estuvo listo a tiempo."
    exit 1
  fi

  sleep 2
done

if "${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -h -1 -W -Q "IF DB_ID('ClinicaIntegralOLTP') IS NOT NULL BEGIN USE ClinicaIntegralOLTP; IF OBJECT_ID('seg.Usuarios','U') IS NOT NULL SELECT 'READY'; END" | grep -q READY; then
  echo "La base ClinicaIntegralOLTP ya existe. Se omite la carga inicial."
  exit 0
fi

echo "Aplicando esquema base y migraciones..."
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/clinica_integral.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/001_semana1_auth.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/002_semana2_citas.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/003_semana3_g1_reset.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/003_semana3_g1_seed.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/004_semana4_turnos_observabilidad.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/005_semana4_pantalla_fairness.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/006_semana4_g2_seed.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/007_semana5_gates_g2_g3.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/008_semana6_clinica_recetas_ordenes.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/009_demo_clinico_semana6.sql
"${SQLCMD}" -S "${SERVER}" -U "${USER}" -P "${PASSWORD}" -C -i /sql/migraciones/010_semana7_dw_etl_metabase.sql

echo "Base lista."

