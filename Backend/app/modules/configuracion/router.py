from typing import Any

from fastapi import APIRouter, Depends, HTTPException

from app.core.security import decode_access_token
from app.modules.common.crud import CrudConfig, CrudRepository
from app.modules.common.schemas import EstadoActivoRequest

router = APIRouter(prefix='/configuracion', tags=['Configuracion'])

parametros_repo = CrudRepository(
    CrudConfig(
        table='cfg.ParametrosSistema',
        pk='IdParametro',
        fields={
            'codigo': 'Codigo',
            'valor': 'Valor',
            'tipo_dato': 'TipoDato',
            'descripcion': 'Descripcion',
            'activo': 'Activo',
        },
        searchable=('Codigo', 'Descripcion'),
        order_by='Codigo',
    )
)


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


@router.get('/parametros')
def listar_parametros(q: str | None = None, activo: bool | None = True, _: int = Depends(usuario_actual_id)):
    return parametros_repo.list(q=q, activo=activo)


@router.get('/parametros/{codigo}')
def obtener_parametro(codigo: str, _: int = Depends(usuario_actual_id)):
    for row in parametros_repo.list(q=codigo, activo=None):
        if row['Codigo'] == codigo:
            return row
    if codigo.isdigit():
        return parametros_repo.get(int(codigo))
    raise HTTPException(status_code=404, detail='PARAMETRO_NO_EXISTE')


@router.post('/parametros')
def crear_parametro(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return parametros_repo.create(payload)


@router.put('/parametros/{parametro_id}')
def actualizar_parametro(parametro_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return parametros_repo.update(parametro_id, payload)


@router.patch('/parametros/{parametro_id}/estado')
def cambiar_estado_parametro(parametro_id: int, payload: EstadoActivoRequest, _: int = Depends(usuario_actual_id)):
    return parametros_repo.set_active(parametro_id, payload.activo)
