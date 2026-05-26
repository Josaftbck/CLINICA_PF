from typing import Any

import pyodbc
from fastapi import APIRouter, Depends

from app.core.database import get_connection
from app.core.security import require_roles

router = APIRouter(prefix='/bi', tags=['BI'])


def require_bi(token_payload: dict = Depends(require_roles('SUPERVISOR', 'AUDITOR'))) -> dict:
    return token_payload


def _rows_to_dicts(cursor) -> list[dict[str, Any]]:
    columns = [column[0] for column in cursor.description]
    return [dict(zip(columns, row)) for row in cursor.fetchall()]


def _query_dw(sql: str, *params: Any) -> list[dict[str, Any]]:
    try:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(sql, *params)
            return _rows_to_dicts(cursor)
    except pyodbc.Error:
        return []


@router.get('/health')
def health_bi():
    return {'message': 'bi ok'}


@router.get('/resumen')
def resumen_bi(_: dict = Depends(require_bi)):
    rows = _query_dw(
        """
        SELECT
            (SELECT COUNT(1) FROM ClinicaIntegralDW.dbo.FactCitas) AS CitasRegistradas,
            (SELECT COUNT(1) FROM ClinicaIntegralDW.dbo.FactAtenciones WHERE IdConsultaOLTP IS NOT NULL) AS AtencionesRegistradas,
            (SELECT COUNT(1) FROM ClinicaIntegralDW.dbo.FactAtenciones WHERE NoShowFlag = 1) AS CitasNoAsistidas,
            (SELECT AVG(CONVERT(DECIMAL(10,2), TiempoEsperaMin)) FROM ClinicaIntegralDW.dbo.FactAtenciones WHERE TiempoEsperaMin IS NOT NULL) AS EsperaPromedioMin
        """
    )
    return rows[0] if rows else {
        'CitasRegistradas': 0,
        'AtencionesRegistradas': 0,
        'CitasNoAsistidas': 0,
        'EsperaPromedioMin': None,
    }


@router.get('/espera')
def espera_promedio(_: dict = Depends(require_bi)):
    return _query_dw(
        """
        SELECT TOP (12) Fecha, Hora, Sede, EsperaPromedioMin
        FROM ClinicaIntegralDW.dbo.vw_Metabase_EsperaPromedioSedeHora
        ORDER BY Fecha DESC, Hora DESC
        """
    )


@router.get('/demanda')
def demanda_vs_atenciones(_: dict = Depends(require_bi)):
    return _query_dw(
        """
        SELECT TOP (12) Fecha, Sede, Servicio, CitasSolicitadas, CitasConfirmadas, Atenciones
        FROM ClinicaIntegralDW.dbo.vw_Metabase_DemandaCitasVsAtendidas
        ORDER BY Fecha DESC
        """
    )


@router.get('/diagnosticos')
def diagnosticos_frecuentes(_: dict = Depends(require_bi)):
    return _query_dw(
        """
        SELECT TOP (8) Anio, Mes, Diagnostico, Cantidad
        FROM ClinicaIntegralDW.dbo.vw_Metabase_TopDiagnosticosMes
        ORDER BY Cantidad DESC
        """
    )


@router.get('/medicamentos')
def medicamentos_frecuentes(_: dict = Depends(require_bi)):
    return _query_dw(
        """
        SELECT TOP (8) Anio, Mes, Especialidad, Medicamento, Cantidad
        FROM ClinicaIntegralDW.dbo.vw_Metabase_TopMedicamentosEspecialidad
        ORDER BY Cantidad DESC
        """
    )
