from datetime import datetime

from pydantic import BaseModel


class AuditoriaResponse(BaseModel):
    id_auditoria: int
    nombre_entidad: str
    id_entidad: str
    accion: str
    id_usuario: int | None = None
    id_rol: int | None = None
    fecha_accion: datetime
    antes_json: str | None = None
    despues_json: str | None = None
    motivo: str | None = None
