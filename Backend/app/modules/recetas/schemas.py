from datetime import datetime

from pydantic import BaseModel, Field


class CrearRecetaRequest(BaseModel):
    id_consulta: int


class AgregarDetalleRecetaRequest(BaseModel):
    id_medicamento: int
    dosis: str = Field(..., max_length=100)
    frecuencia: str = Field(..., max_length=100)
    duracion_dias: int = Field(..., ge=1)
    via_administracion: str | None = Field(default=None, max_length=80)
    notas: str | None = Field(default=None, max_length=250)
    justificacion_duplicidad: str | None = Field(default=None, max_length=250)


class RecetaResponse(BaseModel):
    id_receta: int
    id_consulta: int
    id_paciente: int
    id_medico: int
    emitida_en: datetime
    estado: str


class DetalleRecetaResponse(BaseModel):
    id_detalle_receta: int
    id_receta: int
    id_medicamento: int
    medicamento: str
    id_principio_activo: int
    principio_activo: str
    dosis: str
    frecuencia: str
    duracion_dias: int
    via_administracion: str | None = None
    notas: str | None = None
    justificacion_duplicidad: str | None = None
