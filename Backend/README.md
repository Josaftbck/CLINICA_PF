# Backend modular - Clínica Integral

Estructura base en FastAPI para trabajar por módulos.

## Módulos incluidos
- auth
- usuarios
- catalogos
- pacientes
- citas
- turnos
- consulta_clinica
- recetas
- ordenes
- auditoria
- bi

## Semana 4 - Turnos
Según `Proyecto Final.pdf`, Semana 4 debe entregar:
- Tickets + pantalla pública.
- Prioridades.
- Fairness base.
- Pantalla que actualiza.

Endpoints protegidos con JWT:
```text
GET  /api/tickets/prioridades
GET  /api/tickets
POST /api/tickets/generar
POST /api/tickets/siguiente
POST /api/tickets/{turno_id}/finalizar
GET  /api/pantalla/cola?id_sede={id}&id_servicio={id}
```

Antes de probar, ejecutar las migraciones de Semana 4:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/004_semana4_turnos_observabilidad.sql

sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/005_semana4_pantalla_fairness.sql
```

Para preparar datos del Gate G2:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/006_semana4_g2_seed.sql
```

La salida muestra `ID_CITA`, `ID_PACIENTE`, `ID_SEDE`, `ID_SERVICIO` e `ID_PRIORIDAD_NORMAL`.

## Grafana para Gates
El backend expone métricas Prometheus en:
```text
GET /metrics
```

Levantar Prometheus y Grafana junto con SQL Server:
```bash
docker compose up -d
```

Abrir Grafana en `http://localhost:3000` con usuario `admin` y contraseña `admin`.
El dashboard provisionado es `Clinica Integral - Gates`.
Tambien queda provisionado `Clinica Integral - Base de Datos` para ver:
- estado de conexion a SQL Server
- tamano de la base
- sesiones activas
- filas por tabla
- citas y turnos agrupados por estado
- ocupacion de slots

Para ver el Gate G1 en Grafana mientras corre k6:
```bash
K6_PROMETHEUS_RW_SERVER_URL=http://localhost:9090/api/v1/write \
k6 run -o experimental-prometheus-rw tests/k6/g1_reservas_mismo_slot.js
```

Para Semana 4/G2 de turnos:
```bash
ID_CITA=<ID_CITA> ID_PACIENTE=<ID_PACIENTE> ID_SEDE=<ID_SEDE> ID_SERVICIO=<ID_SERVICIO> ID_PRIORIDAD=<ID_PRIORIDAD_NORMAL> \
TOTAL_TURNOS=500 VUS=50 \
K6_PROMETHEUS_RW_SERVER_URL=http://localhost:9090/api/v1/write \
k6 run -o experimental-prometheus-rw tests/k6/g2_turnos_cola.js
```

Resultado esperado:
```text
HTTP 200 ticket generado: 1
HTTP 409 TICKET_DUPLICADO: 499
Respuestas inesperadas: 0
Total controlado: 500
```

## Semana 5 - Gates G2 y G3
Semana 5 endurece el módulo de turnos para concurrencia:
- `POST /api/tickets/generar` solo genera ticket activo único para cita confirmada.
- `POST /api/tickets/siguiente` toma el siguiente turno de forma atómica.
- `GET /api/pantalla/cola` muestra turno actual y próximos.

Ejecutar primero las migraciones base de turnos y luego Semana 5:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/004_semana4_turnos_observabilidad.sql

sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/005_semana4_pantalla_fairness.sql

sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/006_semana4_g2_seed.sql

sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/007_semana5_gates_g2_g3.sql
```

La salida de `006_semana4_g2_seed.sql` muestra los IDs para G2. La salida de `007_semana5_gates_g2_g3.sql` muestra `ID_SEDE` e `ID_SERVICIO` para G3.

Gate G2:
```bash
ID_CITA=<ID_CITA> ID_PACIENTE=<ID_PACIENTE> ID_SEDE=<ID_SEDE> ID_SERVICIO=<ID_SERVICIO> ID_PRIORIDAD=<ID_PRIORIDAD_NORMAL> \
TOTAL_TURNOS=500 VUS=50 \
K6_PROMETHEUS_RW_SERVER_URL=http://localhost:9090/api/v1/write \
k6 run -o experimental-prometheus-rw tests/k6/g2_turnos_cola.js
```

Resultado esperado G2:
```text
HTTP 200 ticket generado: 1
HTTP 409 TICKET_DUPLICADO: 499
Respuestas inesperadas: 0
Total controlado: 500
```

Gate G3:
```bash
ID_SEDE=<ID_SEDE_G3> ID_SERVICIO=<ID_SERVICIO_G3> \
TOTAL_LLAMADAS=200 VUS=200 \
K6_PROMETHEUS_RW_SERVER_URL=http://localhost:9090/api/v1/write \
k6 run -o experimental-prometheus-rw tests/k6/g3_llamar_siguiente_concurrente.js
```

Resultado esperado G3:
```text
HTTP 200 llamado correcto: 1
HTTP 409 controlado: 199
Respuestas inesperadas: 0
Total controlado: 200
```

Validacion SQL final:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i tests/sql/semana5_validaciones_g2_g3.sql
```

Validacion SQL G2:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C -Q "
USE ClinicaIntegralOLTP;
SELECT c.IdCita, COUNT(t.IdTurno) AS TicketsActivos
FROM age.Citas c
LEFT JOIN tur.Turnos t
  ON t.IdCita = c.IdCita
 AND t.Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
WHERE c.CodigoCita = 'G2-CITA-0001'
GROUP BY c.IdCita;

SELECT COUNT(1) AS DuplicadosActivos
FROM (
  SELECT IdCita
  FROM tur.Turnos
  WHERE IdCita IS NOT NULL
    AND Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
  GROUP BY IdCita
  HAVING COUNT(1) > 1
) d;
"
```

## Semana 6 - Consulta clínica, recetas y órdenes
Aplicar la migración de reglas clínicas:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/008_semana6_clinica_recetas_ordenes.sql
```

Endpoints principales:
```text
POST /api/consultas/abrir
POST /api/consultas/{consulta_id}/signos-vitales
POST /api/consultas/{consulta_id}/diagnosticos
POST /api/consultas/{consulta_id}/cerrar
POST /api/consultas/{consulta_id}/correcciones
POST /api/recetas
POST /api/recetas/{receta_id}/detalle
POST /api/ordenes
POST /api/ordenes/{orden_id}/estado
GET  /api/auditoria
```

Secuencia positiva sugerida:
```bash
# 1. Abrir consulta desde turno LLAMADO o EN_ATENCION
curl -X POST http://127.0.0.1:8000/api/consultas/abrir \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"id_turno":1,"id_medico":1,"motivo_consulta":"Dolor abdominal"}'

# 2. Agregar signos vitales
curl -X POST http://127.0.0.1:8000/api/consultas/1/signos-vitales \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"temperatura":37.2,"frecuencia_cardiaca":82,"presion_sistolica":120,"presion_diastolica":80}'

# 3. Agregar diagnostico
curl -X POST http://127.0.0.1:8000/api/consultas/1/diagnosticos \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"id_diagnostico":1,"tipo_diagnostico":"PRINCIPAL","notas":"Diagnostico inicial"}'

# 4. Cerrar consulta
curl -X POST http://127.0.0.1:8000/api/consultas/1/cerrar \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{}'

# 5. Crear receta desde consulta cerrada
curl -X POST http://127.0.0.1:8000/api/recetas \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"id_consulta":1}'

# 6. Agregar detalle de receta
curl -X POST http://127.0.0.1:8000/api/recetas/1/detalle \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"id_medicamento":1,"dosis":"500 mg","frecuencia":"Cada 8 horas","duracion_dias":5,"via_administracion":"Oral"}'

# 7. Crear orden medica
curl -X POST http://127.0.0.1:8000/api/ordenes \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"id_consulta":1,"id_tipo_orden":1,"notas":"Orden inicial","detalles":[{"nombre_estudio":"Hemograma completo"}]}'

# 8. Cambiar estado de orden
curl -X POST http://127.0.0.1:8000/api/ordenes/1/estado \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"nuevo_estado":"EN_PROCESO","notas":"Recibida por laboratorio"}'
```

Pruebas negativas esperadas:
```text
Abrir consulta con turno EN_COLA -> 422 TURNO_NO_VALIDO_PARA_CONSULTA
Cerrar consulta sin diagnostico -> 422 CONSULTA_SIN_DIAGNOSTICO
Agregar signos a consulta cerrada -> 409 CONSULTA_CERRADA_INMUTABLE
Crear receta con consulta abierta -> 422 CONSULTA_NO_CERRADA
Agregar medicamento alergico -> 422 ALERGIA_MEDICAMENTO
Duplicar principio activo sin justificacion -> 422 PRINCIPIO_ACTIVO_DUPLICADO
Cambiar orden inexistente -> 404 ORDEN_NO_EXISTE
Estado de orden invalido -> 422 ESTADO_ORDEN_INVALIDO
```

## Semana 3 - Gate G1
Objetivo: validar concurrencia de 1000 reservas contra el mismo slot sin sobreventa.

Preparar datos G1:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/003_semana3_g1_seed.sql
```

Reiniciar el slot G1 antes de una corrida limpia:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/003_semana3_g1_reset.sql
```

Ejecutar el Gate:
```bash
ID_SLOT=1 ID_SEDE=1 ID_SERVICIO=1 ID_ESPECIALIDAD=1 ID_PACIENTE_BASE=1 \
TOTAL_RESERVAS=1000 VUS=100 \
K6_PROMETHEUS_RW_SERVER_URL=http://127.0.0.1:9090/api/v1/write \
k6 run -o experimental-prometheus-rw tests/k6/g1_reservas_mismo_slot.js
```

Resultado esperado:
```text
HTTP 200 creadas: 20
HTTP 409 SIN_CUPO: 980
Respuestas inesperadas: 0
Total controlado: 1000
```

Validacion SQL:
```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C -Q "
USE ClinicaIntegralOLTP;
SELECT IdSlot, Capacidad, ConteoReservado, ConteoConfirmado,
       ConteoReservado + ConteoConfirmado AS Ocupados
FROM age.SlotsCita
WHERE IdSlot = 1;

SELECT Estado, COUNT(1) AS Total
FROM age.Citas
WHERE IdSlot = 1
GROUP BY Estado;
"
```

## Arranque local
```bash
python -m venv .venv
source .venv/bin/activate  # en Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

## Variables de entorno sugeridas
Crear un archivo `.env` con:
```env
APP_NAME=Clinica Integral API
APP_ENV=development
APP_DEBUG=true
API_PREFIX=/api
JWT_SECRET=CAMBIAR_ESTA_LLAVE
JWT_ALGORITHM=HS256
JWT_EXPIRE_MINUTES=60
DB_HOST=localhost
DB_PORT=1433
DB_NAME=ClinicaIntegralOLTP
DB_USER=sa
DB_PASSWORD=Clinica_2026_Sql!
DB_DRIVER=ODBC Driver 18 for SQL Server
```
