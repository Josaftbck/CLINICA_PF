from collections import defaultdict
from typing import Any

from fastapi import WebSocket
from starlette.websockets import WebSocketState


class RealtimeConnectionManager:
    def __init__(self):
        self._channels: dict[str, set[WebSocket]] = defaultdict(set)

    async def connect(self, channel: str, websocket: WebSocket) -> None:
        await websocket.accept()
        self._channels[channel].add(websocket)
        await websocket.send_json({'type': 'conexion_establecida', 'channel': channel})

    def disconnect(self, channel: str, websocket: WebSocket) -> None:
        sockets = self._channels.get(channel)
        if not sockets:
            return
        sockets.discard(websocket)
        if not sockets:
            self._channels.pop(channel, None)

    async def broadcast(self, channel: str, message: dict[str, Any]) -> None:
        sockets = list(self._channels.get(channel, set()))
        for websocket in sockets:
            try:
                if websocket.application_state == WebSocketState.CONNECTED:
                    await websocket.send_json(message)
            except RuntimeError:
                self.disconnect(channel, websocket)

    async def broadcast_many(self, channels: list[str], message: dict[str, Any]) -> None:
        for channel in channels:
            await self.broadcast(channel, message)


manager = RealtimeConnectionManager()
