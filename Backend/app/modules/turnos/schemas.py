from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class GenerarTurnoRequest(BaseModel):
    numero_turno: str = Field(..., max_length=30)
    id_cita: int | None = None
    id_paciente: int
    id_sede: int
    id_servicio: int
    id_estacion: int | None = None
    id_prioridad: int
    autorizado_especial_por: int | None = None
    motivo_especial: str | None = Field(default=None, max_length=250)
    idempotency_key: UUID | None = None


class LlamarSiguienteTurnoRequest(BaseModel):
    id_sede: int
    id_servicio: int
    id_estacion: int | None = None


class FinalizarTurnoRequest(BaseModel):
    estado_final: str = Field(default='FINALIZADO', pattern='^(FINALIZADO|NO_SHOW|CANCELADO)$')
    notas: str | None = Field(default=None, max_length=250)


class PrioridadTurnoResponse(BaseModel):
    id_prioridad: int
    codigo: str
    nombre: str
    orden_prioridad: int
    es_especial: bool


class TurnoResponse(BaseModel):
    id_turno: int
    numero_turno: str
    id_cita: int | None = None
    id_paciente: int
    paciente: str | None = None
    id_sede: int
    sede: str | None = None
    id_servicio: int
    servicio: str | None = None
    id_estacion: int | None = None
    estacion: str | None = None
    id_prioridad: int
    prioridad: str | None = None
    estado: str
    emitido_en: datetime
    llamado_en: datetime | None = None
    en_atencion_en: datetime | None = None
    finalizado_en: datetime | None = None
    no_show_en: datetime | None = None


class OperacionTurnoResponse(BaseModel):
    id_turno: int
    estado: str
    mensaje: str


class PantallaTurnoItem(BaseModel):
    id_turno: int
    numero_turno: str
    estado: str
    id_sede: int
    sede: str
    id_servicio: int
    servicio: str
    id_estacion: int | None = None
    estacion: str | None = None
    prioridad: str
    llamado_en: datetime | None = None
    emitido_en: datetime | None = None
    orden_prioridad: int | None = None


class PantallaColaResponse(BaseModel):
    actual: PantallaTurnoItem | None = None
    proximos: list[PantallaTurnoItem]
