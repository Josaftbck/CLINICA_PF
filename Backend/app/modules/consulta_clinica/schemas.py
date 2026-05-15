from datetime import datetime

from pydantic import BaseModel, Field


class AbrirConsultaRequest(BaseModel):
    id_turno: int
    id_medico: int
    motivo_consulta: str | None = Field(default=None, max_length=500)
    hallazgos_clinicos: str | None = None
    evaluacion: str | None = None
    plan_tratamiento: str | None = None


class CerrarConsultaRequest(BaseModel):
    firma_rol_id: int | None = None


class SignosVitalesRequest(BaseModel):
    temperatura: float | None = None
    frecuencia_cardiaca: int | None = None
    frecuencia_respiratoria: int | None = None
    presion_sistolica: int | None = None
    presion_diastolica: int | None = None
    saturacion_oxigeno: int | None = None
    peso_kg: float | None = None
    talla_m: float | None = None


class DiagnosticoConsultaRequest(BaseModel):
    id_diagnostico: int
    tipo_diagnostico: str = Field(default='PRINCIPAL', max_length=30)
    notas: str | None = Field(default=None, max_length=250)


class CorreccionConsultaRequest(BaseModel):
    nota_correccion: str
    motivo: str = Field(..., max_length=250)


class ConsultaResponse(BaseModel):
    id_consulta: int
    id_turno: int
    id_cita: int | None = None
    id_paciente: int
    paciente: str | None = None
    id_medico: int
    abierta_en: datetime
    cerrada_en: datetime | None = None
    estado: str
    motivo_consulta: str | None = None
    hallazgos_clinicos: str | None = None
    evaluacion: str | None = None
    plan_tratamiento: str | None = None
    esta_bloqueada: bool


class SignosVitalesResponse(BaseModel):
    id_signo_vital: int
    id_consulta: int
    temperatura: float | None = None
    frecuencia_cardiaca: int | None = None
    frecuencia_respiratoria: int | None = None
    presion_sistolica: int | None = None
    presion_diastolica: int | None = None
    saturacion_oxigeno: int | None = None
    peso_kg: float | None = None
    talla_m: float | None = None
    registrado_en: datetime


class DiagnosticoConsultaResponse(BaseModel):
    id_diagnostico_consulta: int
    id_consulta: int
    id_diagnostico: int
    codigo_diagnostico: str
    diagnostico: str
    tipo_diagnostico: str
    notas: str | None = None


class CorreccionConsultaResponse(BaseModel):
    id_correccion: int
    id_consulta: int
    nota_correccion: str
    motivo: str
    creado_por: int
    fecha_creacion: datetime
