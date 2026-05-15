# Semana 7 - DW, ETL incremental y Metabase

## Objetivo

Completar la base analítica `ClinicaIntegralDW` sin usar las tablas OLTP como fuente directa de dashboards finales.

La migración crea o completa:

- Dimensiones: `DimFecha`, `DimSede`, `DimServicio`, `DimMedico`, `DimPrioridadTurno`, `DimPaciente`, `DimMedicamento`, `DimDiagnostico`.
- Hechos: `FactCitas`, `FactAtenciones`, `FactRecetas`, `FactOrdenes`, `FactDiagnosticos`.
- Control ETL: `ControlEtl`, `LogEtl`.
- Cubos: `CuboAtencionesDiaSedeEspecialidad`, `CuboEsperaHoraSede`, `CuboPrioridadesSemanaSede`, `CuboRecetasMesEspecialidad`.
- Vistas listas para Metabase: `vw_Metabase_*`.

## Ejecución

Desde `Backend`:

```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/010_semana7_dw_etl_metabase.sql
```

La migración ejecuta una carga inicial full al final:

```sql
EXEC ClinicaIntegralDW.dbo.sp_EtlClinicaIntegral_Incremental
  @VentanaReprocesoMinutos = 10,
  @ForzarFull = 1;
```

## Carga incremental periódica

Para latencia objetivo de 1 a 5 minutos, programar:

```sql
EXEC ClinicaIntegralDW.dbo.sp_EtlClinicaIntegral_Incremental
  @VentanaReprocesoMinutos = 10,
  @ForzarFull = 0;
```

Periodicidad recomendada:

- Demo local: cada 1 minuto.
- Ambiente estable: cada 3 minutos.
- Carga alta o SQL compartido: cada 5 minutos.

La ventana de reproceso evita perder cambios tardíos de estado como `NO_SHOW`, `FINALIZADO`, cierre de consulta u órdenes actualizadas.

## Metabase

Conectar Metabase a `ClinicaIntegralDW` y construir preguntas sobre las vistas:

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

También queda disponible `sql/metabase/semana7_consultas_metabase.sql` con consultas base.

## Separación OLTP vs DW

Metabase debe consultar `ClinicaIntegralDW`. El ETL es el único componente que cruza hacia `ClinicaIntegralOLTP`.

`DimPaciente` no incluye DPI/documento, nombres, teléfono, correo ni dirección. Solo conserva clave operacional, código no sensible y atributos analíticos.
