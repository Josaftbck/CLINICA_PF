from datetime import datetime

from pydantic import BaseModel, Field


class DetalleOrdenRequest(BaseModel):
    nombre_estudio: str = Field(..., max_length=150)
    descripcion: str | None = Field(default=None, max_length=250)


class CrearOrdenRequest(BaseModel):
    id_consulta: int
    id_tipo_orden: int
    rol_responsable_id: int | None = None
    notas: str | None = Field(default=None, max_length=250)
    detalles: list[DetalleOrdenRequest] = Field(default_factory=list)


class CambiarEstadoOrdenRequest(BaseModel):
    nuevo_estado: str = Field(..., pattern='^(SOLICITADA|EN_PROCESO|COMPLETADA|ENTREGADA)$')
    rol_cambiado_por: int | None = None
    notas: str | None = Field(default=None, max_length=250)


class OrdenResponse(BaseModel):
    id_orden: int
    id_consulta: int
    id_paciente: int
    id_medico: int
    id_tipo_orden: int
    tipo_orden: str
    estado: str
    solicitada_en: datetime
    rol_responsable_id: int | None = None
    notas: str | None = None
    paciente: str | None = None
    medico: str | None = None


class DetalleOrdenResponse(BaseModel):
    id_detalle_orden: int
    id_orden: int
    nombre_estudio: str
    descripcion: str | None = None
