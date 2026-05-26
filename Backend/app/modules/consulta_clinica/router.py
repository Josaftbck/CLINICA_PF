from fastapi import APIRouter, Depends

from app.core.security import require_roles
from app.core.database import get_connection
from app.modules.common.crud import rows_to_dicts
from app.modules.realtime.connection_manager import manager
from app.modules.consulta_clinica.schemas import (
    AbrirConsultaRequest,
    CerrarConsultaRequest,
    ConsultaResponse,
    CorreccionConsultaRequest,
    CorreccionConsultaResponse,
    DiagnosticoConsultaRequest,
    DiagnosticoConsultaResponse,
    SignosVitalesRequest,
    SignosVitalesResponse,
)
from app.modules.consulta_clinica.service import ConsultaClinicaService

router = APIRouter(prefix='/consultas', tags=['ConsultaClinica'])
consulta_service = ConsultaClinicaService()


def usuario_actual_id(token_payload: dict = Depends(require_roles('MEDICO'))) -> int:
    return int(token_payload['sub'])


def _sede_por_turno(turno_id: int) -> int | None:
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute('SELECT IdSede FROM tur.Turnos WHERE IdTurno = ?', turno_id)
        row = cursor.fetchone()
        return int(row[0]) if row else None


@router.post('/abrir', response_model=ConsultaResponse)
async def abrir_consulta(payload: AbrirConsultaRequest, usuario_id: int = Depends(usuario_actual_id)):
    result = consulta_service.abrir_consulta(payload)
    await manager.broadcast('admin', {'type': 'consulta_abierta', 'data': result.model_dump(mode='json')})
    await manager.broadcast(f'doctor:{result.id_medico}', {'type': 'consulta_abierta', 'data': result.model_dump(mode='json')})
    sede_id = _sede_por_turno(result.id_turno)
    if sede_id:
        await manager.broadcast(f'recepcion:{sede_id}', {'type': 'consulta_abierta', 'data': result.model_dump(mode='json')})
        await manager.broadcast(f'supervisor:{sede_id}', {'type': 'consulta_abierta', 'data': result.model_dump(mode='json')})
    return result


@router.post('/{consulta_id}/cerrar', response_model=ConsultaResponse)
async def cerrar_consulta(
    consulta_id: int,
    payload: CerrarConsultaRequest | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    result = consulta_service.cerrar_consulta(consulta_id, payload or CerrarConsultaRequest(), usuario_id)
    await manager.broadcast('admin', {'type': 'consulta_cerrada', 'data': result.model_dump(mode='json')})
    await manager.broadcast(f'doctor:{result.id_medico}', {'type': 'consulta_cerrada', 'data': result.model_dump(mode='json')})
    sede_id = _sede_por_turno(result.id_turno)
    if sede_id:
        await manager.broadcast(f'recepcion:{sede_id}', {'type': 'consulta_cerrada', 'data': result.model_dump(mode='json')})
        await manager.broadcast(f'supervisor:{sede_id}', {'type': 'consulta_cerrada', 'data': result.model_dump(mode='json')})
    return result


@router.get('/{consulta_id}/detalle')
def obtener_detalle_consulta(consulta_id: int, usuario_id: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute('SELECT * FROM cli.ConsultasClinicas WHERE IdConsulta = ?', consulta_id)
        consulta_row = cursor.fetchone()
        consulta = dict(zip([column[0] for column in cursor.description], consulta_row)) if consulta_row else None

        cursor.execute('SELECT * FROM cli.SignosVitales WHERE IdConsulta = ? ORDER BY RegistradoEn DESC', consulta_id)
        signos = rows_to_dicts(cursor)
        cursor.execute('SELECT * FROM cli.DiagnosticosConsulta WHERE IdConsulta = ?', consulta_id)
        diagnosticos = rows_to_dicts(cursor)
        cursor.execute('SELECT * FROM rec.Recetas WHERE IdConsulta = ?', consulta_id)
        recetas = rows_to_dicts(cursor)
        cursor.execute('SELECT * FROM ord.OrdenesMedicas WHERE IdConsulta = ?', consulta_id)
        ordenes = rows_to_dicts(cursor)

    return {
        'consulta': consulta,
        'signos_vitales': signos,
        'diagnosticos': diagnosticos,
        'recetas': recetas,
        'ordenes': ordenes,
    }


@router.post('/{consulta_id}/signos-vitales', response_model=SignosVitalesResponse)
def agregar_signos_vitales(
    consulta_id: int,
    payload: SignosVitalesRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    return consulta_service.agregar_signos_vitales(consulta_id, payload)


@router.post('/{consulta_id}/diagnosticos', response_model=DiagnosticoConsultaResponse)
def agregar_diagnostico(
    consulta_id: int,
    payload: DiagnosticoConsultaRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    return consulta_service.agregar_diagnostico(consulta_id, payload)


@router.post('/{consulta_id}/correcciones', response_model=CorreccionConsultaResponse)
def agregar_correccion(
    consulta_id: int,
    payload: CorreccionConsultaRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    return consulta_service.agregar_correccion(consulta_id, payload, usuario_id)
