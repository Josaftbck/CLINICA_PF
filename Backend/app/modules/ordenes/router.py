from fastapi import APIRouter, Depends

from app.core.security import require_roles
from app.modules.realtime.connection_manager import manager
from app.modules.ordenes.schemas import (
    CambiarEstadoOrdenRequest,
    CrearOrdenRequest,
    DetalleOrdenRequest,
    DetalleOrdenResponse,
    OrdenResponse,
)
from app.modules.ordenes.service import OrdenesService

router = APIRouter(prefix='/ordenes', tags=['Ordenes'])
ordenes_service = OrdenesService()


def usuario_actual_id(token_payload: dict = Depends(require_roles('MEDICO', 'TECNICO'))) -> int:
    return int(token_payload['sub'])


@router.get('', response_model=list[OrdenResponse])
@router.get('/', response_model=list[OrdenResponse])
def listar_ordenes(estado: str | None = None, usuario_id: int = Depends(usuario_actual_id)):
    return ordenes_service.listar_ordenes(estado=estado)


@router.post('', response_model=OrdenResponse)
@router.post('/', response_model=OrdenResponse)
async def crear_orden(payload: CrearOrdenRequest, usuario_id: int = Depends(usuario_actual_id)):
    result = ordenes_service.crear_orden(payload, usuario_id)
    await manager.broadcast('admin', {'type': 'orden_creada', 'data': result.model_dump(mode='json')})
    await manager.broadcast(f'doctor:{result.id_medico}', {'type': 'orden_creada', 'data': result.model_dump(mode='json')})
    await manager.broadcast('tecnico:1', {'type': 'orden_creada', 'data': result.model_dump(mode='json')})
    return result


@router.post('/{orden_id}/detalle', response_model=DetalleOrdenResponse)
def agregar_detalle_orden(
    orden_id: int,
    payload: DetalleOrdenRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    return ordenes_service.agregar_detalle(orden_id, payload)


@router.post('/{orden_id}/estado', response_model=OrdenResponse)
async def cambiar_estado_orden(
    orden_id: int,
    payload: CambiarEstadoOrdenRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    result = ordenes_service.cambiar_estado(orden_id, payload, usuario_id)
    await manager.broadcast('admin', {'type': 'orden_estado_actualizado', 'data': result.model_dump(mode='json')})
    await manager.broadcast(f'doctor:{result.id_medico}', {'type': 'orden_estado_actualizado', 'data': result.model_dump(mode='json')})
    await manager.broadcast('tecnico:1', {'type': 'orden_estado_actualizado', 'data': result.model_dump(mode='json')})
    return result
