from pydantic import BaseModel


class SedeResponse(BaseModel):
    id_sede: int
    codigo: str
    nombre: str


class EspecialidadResponse(BaseModel):
    id_especialidad: int
    codigo: str
    nombre: str


class ServicioResponse(BaseModel):
    id_servicio: int
    id_especialidad: int
    codigo: str
    nombre: str
    minutos_slot: int
    capacidad_default: int


class MedicoResponse(BaseModel):
    id_medico: int
    id_usuario: int
    id_especialidad: int
    nombre: str
    numero_colegiado: str


class DiagnosticoResponse(BaseModel):
    id_diagnostico: int
    codigo: str
    nombre: str


class MedicamentoResponse(BaseModel):
    id_medicamento: int
    id_principio_activo: int
    codigo: str
    nombre: str
    principio_activo: str
    presentacion: str | None = None


class TipoOrdenResponse(BaseModel):
    id_tipo_orden: int
    codigo: str
    nombre: str
