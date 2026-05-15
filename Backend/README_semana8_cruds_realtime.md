# Semana 8 - CRUDS, realtime y paneles operativos

Esta etapa agrega la base para operar la clínica sin insertar datos manualmente en SQL.

## CRUDS administrativos

Endpoints principales:

- `GET/POST/PUT/PATCH /api/pacientes`
- `GET/POST/PUT/PATCH /api/usuarios`
- `GET/POST/PUT/PATCH /api/roles`
- `GET/POST/PUT/PATCH /api/permisos`
- `GET/POST/PUT/PATCH /api/catalogos/{catalogo}`
- `GET/POST/PUT/PATCH /api/agenda/horarios-medico`
- `GET/PUT/PATCH /api/agenda/slots`
- `POST /api/agenda/slots/generar`
- `GET/POST/PUT/PATCH /api/configuracion/parametros`
- `GET/POST/PUT /api/tickets/cuotas-especiales`

Ejemplo paciente:

```json
{
  "codigo_paciente": "PAC-0001",
  "dpi_o_documento": "1234567890101",
  "nombres": "Ana",
  "apellidos": "Lopez",
  "fecha_nacimiento": "1990-03-20",
  "sexo": "F",
  "telefono": "5555-0000",
  "correo": "ana@clinica.local",
  "direccion": "Ciudad",
  "es_embarazada": false,
  "tiene_discapacidad": false,
  "es_adulto_mayor": false
}
```

Ejemplo generación de slots:

```json
{
  "desde": "2026-05-13",
  "hasta": "2026-05-20",
  "id_medico": 1
}
```

## WebSockets

Canales disponibles:

- `/api/ws/pantalla/{sede_id}/{servicio_id}`
- `/api/ws/recepcion/{sede_id}`
- `/api/ws/doctor/{medico_id}`
- `/api/ws/admin`
- `/api/ws/estacion/{estacion_id}`

Los sockets notifican cambios. La base de datos sigue siendo modificada por endpoints REST.

Eventos iniciales:

- `turno_generado`
- `turno_llamado`
- `cola_actualizada`
- `turno_finalizado`
- `cita_creada`
- `cita_confirmada`
- `cita_cancelada`
- `consulta_abierta`
- `consulta_cerrada`
- `receta_creada`
- `orden_creada`
- `orden_estado_actualizado`

## Paneles

Snapshots REST:

- `GET /api/paneles/pantalla?sede_id=1&servicio_id=1`
- `GET /api/paneles/recepcion?sede_id=1`
- `GET /api/paneles/doctor?medico_id=1`
- `GET /api/paneles/admin`

Rutas frontend:

- `/pantalla-espera?sedeId=1&servicioId=1`
- `/recepcion?sedeId=1`
- `/doctor?medicoId=1`
- `/admin`
- `/estacion/1`

Para simular la clínica, abre varias pestañas con esas rutas y opera turnos desde `/turnos`.
