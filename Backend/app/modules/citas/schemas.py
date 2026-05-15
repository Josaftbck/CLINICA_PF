from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class ReservarCitaRequest(BaseModel):
    codigo_cita: str
    id_paciente: int
    id_sede: int
    id_servicio: int
    id_especialidad: int
    id_medico: int | None = None
    id_slot: int
    canal: str = 'WEB'
    creada_por: int | None = None
    idempotency_key: UUID | None = None


class ConfirmarCitaRequest(BaseModel):
    notas: str | None = None


class CancelarCitaRequest(BaseModel):
    motivo: str = Field(..., max_length=250)


class ReprogramarCitaRequest(BaseModel):
    codigo_cita: str
    id_slot: int
    id_sede: int | None = None
    id_servicio: int | None = None
    id_especialidad: int | None = None
    id_medico: int | None = None
    canal: str = 'WEB'
    motivo: str | None = Field(default=None, max_length=250)
    idempotency_key: UUID | None = None


class CitaResponse(BaseModel):
    id_cita: int
    codigo_cita: str
    id_paciente: int
    id_sede: int
    id_servicio: int
    id_especialidad: int
    id_medico: int | None = None
    id_slot: int
    estado: str
    expira_en: datetime | None = None
    id_cita_origen: int | None = None


class OperacionCitaResponse(BaseModel):
    id_cita: int
    estado: str
    mensaje: str


class ReprogramarCitaResponse(BaseModel):
    id_cita_original: int
    estado_original: str
    cita_nueva: CitaResponse


class ExpirarCitasResponse(BaseModel):
    citas_expiradas: int


class CitaDetalleResponse(CitaResponse):
    sede: str | None = None
    servicio: str | None = None
    especialidad: str | None = None
    paciente: str | None = None
    inicio_slot: datetime | None = None
    fin_slot: datetime | None = None


class SlotDisponibleResponse(BaseModel):
    id_slot: int
    id_sede: int
    sede: str
    id_servicio: int
    servicio: str
    id_medico: int | None = None
    inicio_slot: datetime
    fin_slot: datetime
    capacidad: int
    cupos_disponibles: int
    estado: str


class PacienteCitaResponse(BaseModel):
    id_paciente: int
    codigo_paciente: str
    nombre_completo: str
