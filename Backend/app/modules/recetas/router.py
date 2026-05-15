from fastapi import APIRouter, Depends

from app.core.security import decode_access_token
from app.modules.realtime.connection_manager import manager
from app.modules.recetas.schemas import (
    AgregarDetalleRecetaRequest,
    CrearRecetaRequest,
    DetalleRecetaResponse,
    RecetaResponse,
)
from app.modules.recetas.service import RecetasService

router = APIRouter(prefix='/recetas', tags=['Recetas'])
recetas_service = RecetasService()


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


@router.post('', response_model=RecetaResponse)
@router.post('/', response_model=RecetaResponse)
async def crear_receta(payload: CrearRecetaRequest, usuario_id: int = Depends(usuario_actual_id)):
    result = recetas_service.crear_receta(payload)
    await manager.broadcast('admin', {'type': 'receta_creada', 'data': result.model_dump(mode='json')})
    await manager.broadcast(f'doctor:{result.id_medico}', {'type': 'receta_creada', 'data': result.model_dump(mode='json')})
    return result


@router.post('/{receta_id}/detalle', response_model=DetalleRecetaResponse)
def agregar_detalle_receta(
    receta_id: int,
    payload: AgregarDetalleRecetaRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    return recetas_service.agregar_detalle(receta_id, payload, usuario_id)
