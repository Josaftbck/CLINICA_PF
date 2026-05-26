from fastapi import APIRouter, Depends

from app.core.security import require_roles
from app.modules.common.crud import CrudConfig, CrudRepository
from app.modules.realtime.connection_manager import manager
from app.modules.realtime.events import turno_channels, turno_event_payload
from app.modules.turnos.schemas import (
    FinalizarTurnoRequest,
    GenerarTurnoRequest,
    LlamarSiguienteTurnoRequest,
    OperacionTurnoResponse,
    PantallaColaResponse,
    PrioridadTurnoResponse,
    TurnoResponse,
)
from app.modules.turnos.service import TurnosService

router = APIRouter(prefix='/tickets', tags=['Turnos'])
pantalla_router = APIRouter(prefix='/pantalla', tags=['Pantalla de cola'])
turnos_service = TurnosService()
cuotas_repo = CrudRepository(
    CrudConfig(
        table='tur.CuotaTurnoEspecial',
        pk='IdCuota',
        fields={
            'id_sede': 'IdSede',
            'id_servicio': 'IdServicio',
            'fecha_cuota': 'FechaCuota',
            'maximo_especiales': 'MaximoEspeciales',
            'usados_especiales': 'UsadosEspeciales',
        },
        active_column=None,
        order_by='FechaCuota DESC',
    )
)


def usuario_actual_id(token_payload: dict = Depends(require_roles('RECEPCION', 'SUPERVISOR'))) -> int:
    return int(token_payload['sub'])


@router.get('/prioridades', response_model=list[PrioridadTurnoResponse])
def listar_prioridades(usuario_id: int = Depends(usuario_actual_id)):
    return turnos_service.listar_prioridades()


@router.get('/cuotas-especiales')
def listar_cuotas_especiales(usuario_id: int = Depends(usuario_actual_id)):
    return cuotas_repo.list()


@router.post('/cuotas-especiales')
def crear_cuota_especial(payload: dict, usuario_id: int = Depends(usuario_actual_id)):
    return cuotas_repo.create(payload)


@router.put('/cuotas-especiales/{cuota_id}')
def actualizar_cuota_especial(cuota_id: int, payload: dict, usuario_id: int = Depends(usuario_actual_id)):
    return cuotas_repo.update(cuota_id, payload)


@router.get('', response_model=list[TurnoResponse])
def listar_turnos(
    estado: str | None = None,
    id_sede: int | None = None,
    id_servicio: int | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    return turnos_service.listar_turnos(estado=estado, id_sede=id_sede, id_servicio=id_servicio)


@router.post('/generar', response_model=TurnoResponse)
async def generar_turno(
    payload: GenerarTurnoRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    turno = turnos_service.generar_turno(payload, usuario_id)
    await manager.broadcast_many(
        turno_channels(turno),
        {'type': 'turno_generado', 'data': turno_event_payload(turno)},
    )
    await _broadcast_cola(turno)
    return turno


@router.post('/siguiente', response_model=TurnoResponse)
async def llamar_siguiente(
    payload: LlamarSiguienteTurnoRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    turno = turnos_service.llamar_siguiente(payload, usuario_id)
    await manager.broadcast_many(
        turno_channels(turno),
        {'type': 'turno_llamado', 'data': turno_event_payload(turno)},
    )
    await _broadcast_cola(turno)
    return turno


@router.post('/{turno_id}/finalizar', response_model=OperacionTurnoResponse)
async def finalizar_turno(
    turno_id: int,
    payload: FinalizarTurnoRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    result = turnos_service.finalizar_turno(turno_id, payload, usuario_id)
    await manager.broadcast('admin', {'type': 'turno_finalizado', 'data': result.model_dump(mode='json')})
    return result


@pantalla_router.get('/cola', response_model=PantallaColaResponse)
def obtener_pantalla_cola(
    id_sede: int,
    id_servicio: int,
    id_estacion: int | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    return turnos_service.obtener_pantalla_cola(
        id_sede=id_sede,
        id_servicio=id_servicio,
        id_estacion=id_estacion,
    )


async def _broadcast_cola(turno: TurnoResponse) -> None:
    pantalla = turnos_service.obtener_pantalla_cola(
        id_sede=turno.id_sede,
        id_servicio=turno.id_servicio,
        id_estacion=turno.id_estacion,
    )
    await manager.broadcast(
        f'pantalla:{turno.id_sede}:{turno.id_servicio}',
        {'type': 'cola_actualizada', 'data': pantalla.model_dump(mode='json')},
    )
    await manager.broadcast(
        f'recepcion:{turno.id_sede}',
        {'type': 'cola_actualizada', 'data': pantalla.model_dump(mode='json')},
    )
