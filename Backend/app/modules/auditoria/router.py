from fastapi import APIRouter, Depends

from app.core.security import decode_access_token
from app.modules.auditoria.schemas import AuditoriaResponse
from app.modules.auditoria.service import AuditoriaService

router = APIRouter(prefix='/auditoria', tags=['Auditoria'])
auditoria_service = AuditoriaService()


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


@router.get('', response_model=list[AuditoriaResponse])
@router.get('/', response_model=list[AuditoriaResponse])
def listar_auditoria(
    nombre_entidad: str | None = None,
    id_entidad: str | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    return auditoria_service.listar_auditoria(nombre_entidad=nombre_entidad, id_entidad=id_entidad)
