from fastapi import APIRouter, Depends

from app.core.security import decode_access_token
from app.modules.realtime.connection_manager import manager
from app.modules.citas.schemas import (
    CancelarCitaRequest,
    CitaDetalleResponse,
    CitaResponse,
    ConfirmarCitaRequest,
    ExpirarCitasResponse,
    OperacionCitaResponse,
    ReprogramarCitaRequest,
    ReprogramarCitaResponse,
    ReservarCitaRequest,
    PacienteCitaResponse,
    SlotDisponibleResponse,
)
from app.modules.citas.service import CitasService

router = APIRouter(tags=['Citas'])
citas_service = CitasService()


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


@router.get('/citas', response_model=list[CitaDetalleResponse])
def listar_citas(
    estado: str | None = None,
    id_paciente: int | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    return citas_service.listar_citas(estado=estado, id_paciente=id_paciente)


@router.get('/citas/pacientes', response_model=list[PacienteCitaResponse])
def listar_pacientes_para_citas(usuario_id: int = Depends(usuario_actual_id)):
    return citas_service.listar_pacientes_para_citas()


@router.get('/citas/{cita_id}', response_model=CitaDetalleResponse)
def obtener_cita(cita_id: int, usuario_id: int = Depends(usuario_actual_id)):
    return citas_service.obtener_cita(cita_id)


@router.get('/agenda/slots-disponibles', response_model=list[SlotDisponibleResponse])
def listar_slots_disponibles(
    id_sede: int | None = None,
    id_servicio: int | None = None,
    fecha: str | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    return citas_service.listar_slots_disponibles(
        id_sede=id_sede,
        id_servicio=id_servicio,
        fecha=fecha,
    )


@router.post('/reservar/cita', response_model=CitaResponse)
async def reservar_cita(
    payload: ReservarCitaRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    result = citas_service.reservar_cita(payload, usuario_id)
    await manager.broadcast('admin', {'type': 'cita_creada', 'data': result.model_dump(mode='json')})
    await manager.broadcast(f'recepcion:{result.id_sede}', {'type': 'cita_creada', 'data': result.model_dump(mode='json')})
    return result


@router.post('/reservar/cita/{cita_id}/confirmar', response_model=OperacionCitaResponse)
async def confirmar_cita(
    cita_id: int,
    payload: ConfirmarCitaRequest | None = None,
    usuario_id: int = Depends(usuario_actual_id),
):
    result = citas_service.confirmar_cita(cita_id, payload or ConfirmarCitaRequest(), usuario_id)
    await manager.broadcast('admin', {'type': 'cita_confirmada', 'data': result.model_dump(mode='json')})
    return result


@router.post('/reservar/cita/{cita_id}/cancelar', response_model=OperacionCitaResponse)
async def cancelar_cita(
    cita_id: int,
    payload: CancelarCitaRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    result = citas_service.cancelar_cita(cita_id, payload, usuario_id)
    await manager.broadcast('admin', {'type': 'cita_cancelada', 'data': result.model_dump(mode='json')})
    return result


@router.post('/reservar/cita/{cita_id}/reprogramar', response_model=ReprogramarCitaResponse)
def reprogramar_cita(
    cita_id: int,
    payload: ReprogramarCitaRequest,
    usuario_id: int = Depends(usuario_actual_id),
):
    return citas_service.reprogramar_cita(cita_id, payload, usuario_id)


@router.post('/reservar/citas/expirar', response_model=ExpirarCitasResponse)
def expirar_citas_pendientes(usuario_id: int = Depends(usuario_actual_id)):
    return citas_service.expirar_citas_pendientes(usuario_id)
