from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from app.modules.realtime.connection_manager import manager

router = APIRouter(prefix='/ws', tags=['Realtime'])


@router.websocket('/pantalla/{sede_id}/{servicio_id}')
async def ws_pantalla(websocket: WebSocket, sede_id: int, servicio_id: int):
    await _listen(websocket, f'pantalla:{sede_id}:{servicio_id}')


@router.websocket('/recepcion/{sede_id}')
async def ws_recepcion(websocket: WebSocket, sede_id: int):
    await _listen(websocket, f'recepcion:{sede_id}')


@router.websocket('/doctor/{medico_id}')
async def ws_doctor(websocket: WebSocket, medico_id: int):
    await _listen(websocket, f'doctor:{medico_id}')


@router.websocket('/admin')
async def ws_admin(websocket: WebSocket):
    await _listen(websocket, 'admin')


@router.websocket('/tecnico/{sede_id}')
async def ws_tecnico(websocket: WebSocket, sede_id: int):
    await _listen(websocket, f'tecnico:{sede_id}')


@router.websocket('/supervisor/{sede_id}')
async def ws_supervisor(websocket: WebSocket, sede_id: int):
    await _listen(websocket, f'supervisor:{sede_id}')


@router.websocket('/auditoria')
async def ws_auditoria(websocket: WebSocket):
    await _listen(websocket, 'auditoria')


@router.websocket('/estacion/{estacion_id}')
async def ws_estacion(websocket: WebSocket, estacion_id: int):
    await _listen(websocket, f'estacion:{estacion_id}')


async def _listen(websocket: WebSocket, channel: str) -> None:
    await manager.connect(channel, websocket)
    try:
        while True:
            message = await websocket.receive_text()
            if message.lower() == 'ping':
                await websocket.send_json({'type': 'pong', 'channel': channel})
    except WebSocketDisconnect:
        manager.disconnect(channel, websocket)
