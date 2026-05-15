# Metabase - Semana 7

## 1. Levantar Metabase

Desde la raiz del proyecto:

```bash
docker compose up -d metabase
```

Abrir:

```text
http://localhost:3001
```

La primera vez Metabase pide crear un usuario administrador.

## 2. Crear usuario SQL de solo lectura

Ejecutar:

```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i sql/metabase/crear_usuario_metabase.sql
```

## 3. Conectar Metabase a SQL Server

En Metabase, agregar base de datos:

```text
Motor: SQL Server
Host: sqlserver
Puerto: 1433
Base de datos: ClinicaIntegralDW
Usuario: ClinicaMetabaseReader
Password: Metabase_2026_Read!
```

Si se configura desde el navegador fuera de Docker y `sqlserver` no resuelve, usar:

```text
Host: host.docker.internal
```

## 4. Datasets recomendados

Usar estas vistas de `ClinicaIntegralDW`:

- `vw_Metabase_EsperaPromedioSedeHora`
- `vw_Metabase_SlaMedicoEspecialidad`
- `vw_Metabase_NoShowDiaHoraSede`
- `vw_Metabase_TopDiagnosticosMes`
- `vw_Metabase_TopMedicamentosEspecialidad`
- `vw_Metabase_DemandaCitasVsAtendidas`
- `vw_Metabase_ProductividadPacientesHoraMedico`
- `vw_Metabase_PrioridadesFairness`
- `vw_Metabase_BacklogTurnosServicio`
- `vw_Metabase_TiemposAtencionServicio`

Tambien estan las consultas base en:

```text
sql/metabase/semana7_consultas_metabase.sql
```

## 5. Dashboard mínimo

Crear un dashboard llamado:

```text
Semana 7 - Clínica Integral BI
```

Tarjetas sugeridas:

1. Línea: espera promedio por hora y sede.
2. Tabla/barra: SLA por médico y especialidad.
3. Barra: no-show por día/hora y sede.
4. Tabla: top diagnósticos por mes.
5. Tabla/barra: top medicamentos por especialidad.
6. Línea/barra: citas solicitadas vs atendidas.
7. Barra: pacientes por hora por médico.
8. Pie/barra apilada: prioridades por semana y sede.
9. Tabla: backlog de turnos por servicio.
10. Barra: tiempo promedio de atención por servicio.

## 6. Refresco near real-time

El DW se refresca con:

```sql
EXEC ClinicaIntegralDW.dbo.sp_EtlClinicaIntegral_Incremental
  @VentanaReprocesoMinutos = 10,
  @ForzarFull = 0;
```

Periodicidad recomendada: cada 1 a 5 minutos.
