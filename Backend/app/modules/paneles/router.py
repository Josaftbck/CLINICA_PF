from fastapi import APIRouter, Depends

from app.core.database import get_connection
from app.core.security import require_roles
from app.modules.common.crud import rows_to_dicts
from app.modules.turnos.service import TurnosService

router = APIRouter(prefix='/paneles', tags=['Paneles'])
turnos_service = TurnosService()


def require_recepcion(token_payload: dict = Depends(require_roles('RECEPCION', 'SUPERVISOR'))) -> dict:
    return token_payload


def require_medico(token_payload: dict = Depends(require_roles('MEDICO'))) -> dict:
    return token_payload


def require_admin(token_payload: dict = Depends(require_roles('SUPERVISOR', 'AUDITOR'))) -> dict:
    return token_payload


@router.get('/pantalla')
def snapshot_pantalla(sede_id: int, servicio_id: int, estacion_id: int | None = None):
    return turnos_service.obtener_pantalla_cola(
        id_sede=sede_id,
        id_servicio=servicio_id,
        id_estacion=estacion_id,
    )


@router.get('/recepcion')
def snapshot_recepcion(sede_id: int, _: dict = Depends(require_recepcion)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT TOP (100)
                t.IdTurno,
                t.NumeroTurno,
                t.Estado,
                t.IdSede,
                t.IdServicio,
                t.IdEstacion,
                t.EmitidoEn,
                p.Nombres + ' ' + p.Apellidos AS Paciente,
                pr.Nombre AS Prioridad,
                s.Nombre AS Servicio,
                e.Nombre AS Estacion
            FROM tur.Turnos t
            INNER JOIN pac.Pacientes p ON p.IdPaciente = t.IdPaciente
            INNER JOIN cat.PrioridadesTurno pr ON pr.IdPrioridad = t.IdPrioridad
            INNER JOIN cat.Servicios s ON s.IdServicio = t.IdServicio
            LEFT JOIN cat.Estaciones e ON e.IdEstacion = t.IdEstacion
            WHERE t.IdSede = ?
              AND t.Estado IN ('GENERADO','EN_COLA','LLAMADO','EN_ATENCION')
            ORDER BY t.EmitidoEn DESC
            """,
            sede_id,
        )
        turnos = rows_to_dicts(cursor)

    return {'sede_id': sede_id, 'turnos': turnos, 'total': len(turnos)}


@router.get('/doctor')
def snapshot_doctor(medico_id: int, _: dict = Depends(require_medico)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT TOP (100)
                t.IdTurno,
                t.NumeroTurno,
                t.Estado,
                t.LlamadoEn,
                p.Nombres + ' ' + p.Apellidos AS Paciente,
                c.IdConsulta,
                c.Estado AS EstadoConsulta
            FROM tur.Turnos t
            INNER JOIN pac.Pacientes p ON p.IdPaciente = t.IdPaciente
            LEFT JOIN cli.ConsultasClinicas c ON c.IdTurno = t.IdTurno
            WHERE (c.IdMedico = ? OR c.IdMedico IS NULL)
              AND t.Estado IN ('LLAMADO','EN_ATENCION')
            ORDER BY ISNULL(t.LlamadoEn, t.EmitidoEn) DESC
            """,
            medico_id,
        )
        return {'medico_id': medico_id, 'turnos': rows_to_dicts(cursor)}


@router.get('/admin')
def snapshot_admin(_: dict = Depends(require_admin)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT
                (SELECT COUNT(*) FROM pac.Pacientes WHERE Activo = 1) AS PacientesActivos,
                (SELECT COUNT(*) FROM age.Citas WHERE CAST(SolicitadaEn AS DATE) = CAST(SYSDATETIME() AS DATE)) AS CitasHoy,
                (SELECT COUNT(*) FROM tur.Turnos WHERE CAST(EmitidoEn AS DATE) = CAST(SYSDATETIME() AS DATE)) AS TurnosHoy,
                (SELECT COUNT(*) FROM cli.ConsultasClinicas WHERE CAST(AbiertaEn AS DATE) = CAST(SYSDATETIME() AS DATE)) AS ConsultasHoy
            """
        )
        row = cursor.fetchone()
        columns = [column[0] for column in cursor.description]
        return dict(zip(columns, row))
