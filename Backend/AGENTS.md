# AGENTS.md — Clínica Integral

## 1. Propósito

Este repositorio implementa el proyecto **Clínica Integral** con enfoque **BD-first** sobre SQL Server.
La lógica crítica del negocio debe vivir en **Stored Procedures (SP)**, constraints, índices y validaciones de base de datos.
El backend no debe reemplazar las reglas críticas; debe orquestarlas y exponerlas por API.

## 2. Bases de datos oficiales

Se deben usar exactamente estas dos bases:

- `ClinicaIntegralOLTP` → operación diaria del sistema
- `ClinicaIntegralDW` → analítica, hechos, dimensiones, cubos y Metabase

## 3. Arquitectura esperada

### 3.1 Capa transaccional (OLTP)
Contiene:
- seguridad
- pacientes
- catálogos
- agenda/citas
- turnos
- consulta clínica
- recetas
- órdenes
- auditoría
- configuración
- idempotencia

### 3.2 Capa analítica (DW)
Contiene:
- dimensiones
- hechos
- agregados/cubos
- procesos ETL

### 3.3 Capa backend
Debe estar organizada por módulos, por ejemplo:
- `auth`
- `usuarios`
- `catalogos`
- `pacientes`
- `citas`
- `turnos`
- `consulta_clinica`
- `recetas`
- `ordenes`
- `auditoria`
- `bi`

## 4. Convenciones obligatorias

### 4.1 Convención de nombres
- Bases: `ClinicaIntegralOLTP`, `ClinicaIntegralDW`
- Tablas: en español y con PascalCase, por ejemplo `Pacientes`, `Citas`, `Turnos`
- PK: `Id<Entidad>`
- FK: `Id<EntidadReferenciada>`
- SP: `<schema>.sp_<Accion><Entidad>` o `<schema>.sp_<Accion>_<Entidad>`
- Índices:
  - `IX_<Tabla>_<Columnas>`
  - `UX_<Tabla>_<Regla>`
  - `FK_<TablaHija>_<TablaPadre>`

### 4.2 Schemas actuales
- `seg` = seguridad
- `pac` = pacientes
- `cat` = catálogos
- `age` = agenda/citas
- `tur` = turnos
- `cli` = clínica
- `rec` = recetas
- `ord` = órdenes
- `aud` = auditoría
- `cfg` = configuración
- `tec` = técnico/idempotencia

> Si el equipo decide migrar a nombres completos (`seguridad`, `pacientes`, etc.), todos los scripts, SP y backend deben mantenerse consistentes.

## 5. Principios técnicos no negociables

1. **No mover lógica crítica al frontend.**
2. **No duplicar lógica crítica entre backend y SQL Server.**
3. **Toda operación crítica debe pasar por SP transaccional.**
4. **Toda regla importante debe quedar protegida por constraints/índices cuando aplique.**
5. **Los cambios a la BD deben ir versionados por scripts SQL.**
6. **Los scripts deben poder ejecutarse en instalación limpia y en evolución.**

## 6. Módulos funcionales del sistema

### 6.1 Seguridad
Tablas clave:
- `seg.Roles`
- `seg.Permisos`
- `seg.RolPermiso`
- `seg.Usuarios`
- `seg.SesionesUsuario`

Backend:
- login
- JWT
- sesión
- usuario actual
- autorización por rol

### 6.2 Pacientes
Tablas clave:
- `pac.Pacientes`
- `pac.ContactosPaciente`
- `pac.AlergiasPaciente`

### 6.3 Catálogos clínicos
Tablas clave:
- `cat.Sedes`
- `cat.Especialidades`
- `cat.Servicios`
- `cat.Medicos`
- `cat.Estaciones`
- `cat.PrioridadesTurno`
- `cat.TiposOrden`
- `cat.PrincipiosActivos`
- `cat.Medicamentos`
- `cat.Diagnosticos`

### 6.4 Agenda y citas
Tablas clave:
- `age.HorariosMedico`
- `age.SlotsCita`
- `age.Citas`
- `age.HistorialEstadoCita`

### 6.5 Turnos y cola
Tablas clave:
- `tur.CuotaTurnoEspecial`
- `tur.ContadoresFairnessCola`
- `tur.Turnos`
- `tur.HistorialEstadoTurno`
- `tur.SnapshotsPantallaCola`

### 6.6 Consulta clínica
Tablas clave:
- `cli.ConsultasClinicas`
- `cli.SignosVitales`
- `cli.DiagnosticosConsulta`
- `cli.CorreccionesConsulta`

### 6.7 Recetas
Tablas clave:
- `rec.Recetas`
- `rec.DetalleReceta`

### 6.8 Órdenes
Tablas clave:
- `ord.OrdenesMedicas`
- `ord.DetalleOrden`
- `ord.HistorialEstadoOrden`

### 6.9 Auditoría y técnico
Tablas clave:
- `aud.Auditoria`
- `cfg.ParametrosSistema`
- `tec.SolicitudesIdempotentes`

### 6.10 Data Warehouse
Tablas clave:
- `dbo.DimFecha`
- `dbo.DimSede`
- `dbo.DimServicio`
- `dbo.DimMedico`
- `dbo.DimPrioridadTurno`
- `dbo.DimPaciente`
- `dbo.FactCitas`
- `dbo.FactAtenciones`
- `dbo.FactRecetas`
- `dbo.FactOrdenes`
- `dbo.CuboAtencionesDiaSedeEspecialidad`
- `dbo.CuboEsperaHoraSede`
- `dbo.CuboPrioridadesSemanaSede`
- `dbo.CuboRecetasMesEspecialidad`

## 7. Stored Procedures requeridos por etapa

### 7.1 Semana 1
Objetivo:
- Docker arriba
- Auth
- BD base
- login
- schema inicial

SP mínimos recomendados:
- `seg.sp_LoginUsuario`
- `seg.sp_RegistrarSesionUsuario`

### 7.2 Semana 2
Objetivo:
- citas operativas
- reservar
- confirmar
- cancelar
- reprogramar
- sin sobreventa

SP mínimos:
- `age.sp_ReservarCita`
- `age.sp_ConfirmarCita`
- `age.sp_CancelarCita`
- `age.sp_ReprogramarCita`
- `age.sp_ExpirarCitasPendientes`

### 7.3 Semana 3
Objetivo:
- pasar Gate G1

Requisito:
- soportar 1000 reservas al mismo slot
- confirmadas o reservadas válidas <= capacidad
- el resto debe fallar controladamente
- cero duplicados lógicos

## 8. Endpoints API mínimos

### Auth
- `POST /api/auth/login`
- `GET /api/auth/me`

### Citas
- `POST /api/reservar/cita`
- `POST /api/reservar/cita/{citaId}/confirmar`
- `POST /api/reservar/cita/{citaId}/cancelar`
- `POST /api/reservar/cita/{citaId}/reprogramar`

## 9. Flujo de trabajo del equipo

### 9.1 Instalación limpia
1. Levantar Docker
2. Conectarse a SQL Server
3. Ejecutar script maestro de instalación
4. Levantar backend
5. Probar login
6. Probar módulo actual

### 9.2 Cambios evolutivos
Cada cambio nuevo debe ir en:
- una migración SQL nueva
- o un archivo nuevo de SP
- o una nueva versión del script del módulo

Nunca editar silenciosamente la base de otro integrante sin dejar script.

### 9.3 Estructura sugerida de scripts
- `00_instalacion_maestra.sql`
- `01_seguridad.sql`
- `02_catalogos.sql`
- `03_pacientes.sql`
- `04_agenda_citas.sql`
- `05_turnos.sql`
- `06_consulta_clinica.sql`
- `07_recetas.sql`
- `08_ordenes.sql`
- `09_auditoria.sql`
- `10_dw.sql`
- `migraciones/`

## 10. Definition of Done (DoD)

Un módulo no se considera terminado si no cumple todo esto:

1. Tabla(s) creadas
2. FK/CK/UNIQUE/índices creados
3. SP del módulo creado(s)
4. Datos semilla si aplica
5. Router del backend creado
6. Service del backend creado
7. Repository o acceso SQL creado
8. Request/response model definido
9. Prueba positiva
10. Prueba negativa
11. Documentación mínima actualizada

## 11. Control de calidad por parámetro

### Citas
- no sobre-reserva
- estados válidos
- capacidad por slot
- idempotencia
- ventana mínima de reprogramación
- máximo por especialidad
- expiración de pendientes

### Turnos
- un turno activo por cita
- prioridades válidas
- fairness
- especial solo con supervisor
- no duplicidad en llamado

### Consulta clínica
- solo abre desde turno válido
- cierre bloquea edición
- corrección append-only
- mínimo un diagnóstico

### Recetas
- solo desde consulta cerrada
- bloqueo por alergias
- no duplicar principio activo sin justificación

### Órdenes
- estados válidos
- historial de cambios
- responsable por rol

## 12. Reglas para Codex

Codex debe asumir estas reglas al generar o modificar código:

1. Priorizar SQL Server como fuente de verdad del negocio.
2. No mover reglas críticas del SQL al frontend.
3. Reutilizar la estructura modular existente del backend.
4. Generar código legible, mantenible y en español donde aplique.
5. Respetar exactamente nombres de tablas, columnas, SP y bases existentes.
6. Si falta una regla del proyecto, proponerla como migración o SP nuevo.
7. No romper compatibilidad con Docker.
8. Todo cambio relevante debe venir acompañado de explicación y orden de ejecución.

## 13. Orden de trabajo recomendado

1. Semana 1:
   - Auth + login
   - JWT
   - sesión
2. Semana 2:
   - citas
   - reservar/confirmar/cancelar/reprogramar
3. Semana 3:
   - carga G1
   - validación concurrencia
4. Luego:
   - turnos
   - consulta clínica
   - recetas
   - órdenes
   - DW / ETL / cubos

## 14. Resultado esperado para Codex

Cuando Codex reciba este archivo debe ser capaz de:
- entender la estructura lógica del sistema
- identificar las dos bases oficiales
- respetar el esquema modular del backend
- respetar el enfoque BD-first
- proponer archivos, SP y rutas coherentes
- generar backend y scripts de forma organizada
