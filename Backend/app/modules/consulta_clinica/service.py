from fastapi import HTTPException

from app.modules.consulta_clinica.repository import ConsultaClinicaRepository, ConsultaClinicaSqlError
from app.modules.consulta_clinica.schemas import (
    ConsultaResponse,
    CorreccionConsultaResponse,
    DiagnosticoConsultaResponse,
    SignosVitalesResponse,
)


SQL_ERROR_HTTP_STATUS = {
    'TURNO_NO_EXISTE': 404,
    'TURNO_NO_VALIDO_PARA_CONSULTA': 422,
    'CONSULTA_ABIERTA_EXISTENTE': 409,
    'CONSULTA_NO_EXISTE': 404,
    'CONSULTA_SIN_DIAGNOSTICO': 422,
    'CONSULTA_CERRADA_INMUTABLE': 409,
    'DIAGNOSTICO_NO_VALIDO': 422,
    'MOTIVO_CORRECCION_REQUERIDO': 422,
}


def _consulta_response(row: dict) -> ConsultaResponse:
    return ConsultaResponse(
        id_consulta=row['IdConsulta'],
        id_turno=row['IdTurno'],
        id_cita=row.get('IdCita'),
        id_paciente=row['IdPaciente'],
        paciente=row.get('Paciente'),
        id_medico=row['IdMedico'],
        abierta_en=row['AbiertaEn'],
        cerrada_en=row.get('CerradaEn'),
        estado=row['Estado'],
        motivo_consulta=row.get('MotivoConsulta'),
        hallazgos_clinicos=row.get('HallazgosClinicos'),
        evaluacion=row.get('Evaluacion'),
        plan_tratamiento=row.get('PlanTratamiento'),
        esta_bloqueada=bool(row['EstaBloqueada']),
    )


class ConsultaClinicaService:
    def __init__(self, repository: ConsultaClinicaRepository | None = None):
        self.repository = repository or ConsultaClinicaRepository()

    def _handle_sql_error(self, exc: ConsultaClinicaSqlError) -> None:
        raise HTTPException(status_code=SQL_ERROR_HTTP_STATUS.get(exc.code, 400), detail=exc.code) from exc

    def abrir_consulta(self, payload) -> ConsultaResponse:
        try:
            return _consulta_response(self.repository.abrir_consulta(payload))
        except ConsultaClinicaSqlError as exc:
            self._handle_sql_error(exc)

    def cerrar_consulta(self, consulta_id: int, payload, usuario_id: int) -> ConsultaResponse:
        try:
            return _consulta_response(self.repository.cerrar_consulta(consulta_id, usuario_id, payload.firma_rol_id))
        except ConsultaClinicaSqlError as exc:
            self._handle_sql_error(exc)

    def agregar_signos_vitales(self, consulta_id: int, payload) -> SignosVitalesResponse:
        try:
            row = self.repository.agregar_signos_vitales(consulta_id, payload)
        except ConsultaClinicaSqlError as exc:
            self._handle_sql_error(exc)
        return SignosVitalesResponse(
            id_signo_vital=row['IdSignoVital'],
            id_consulta=row['IdConsulta'],
            temperatura=float(row['Temperatura']) if row.get('Temperatura') is not None else None,
            frecuencia_cardiaca=row.get('FrecuenciaCardiaca'),
            frecuencia_respiratoria=row.get('FrecuenciaRespiratoria'),
            presion_sistolica=row.get('PresionSistolica'),
            presion_diastolica=row.get('PresionDiastolica'),
            saturacion_oxigeno=row.get('SaturacionOxigeno'),
            peso_kg=float(row['PesoKg']) if row.get('PesoKg') is not None else None,
            talla_m=float(row['TallaM']) if row.get('TallaM') is not None else None,
            registrado_en=row['RegistradoEn'],
        )

    def agregar_diagnostico(self, consulta_id: int, payload) -> DiagnosticoConsultaResponse:
        try:
            row = self.repository.agregar_diagnostico(consulta_id, payload)
        except ConsultaClinicaSqlError as exc:
            self._handle_sql_error(exc)
        return DiagnosticoConsultaResponse(
            id_diagnostico_consulta=row['IdDiagnosticoConsulta'],
            id_consulta=row['IdConsulta'],
            id_diagnostico=row['IdDiagnostico'],
            codigo_diagnostico=row['CodigoDiagnostico'],
            diagnostico=row['Diagnostico'],
            tipo_diagnostico=row['TipoDiagnostico'],
            notas=row.get('Notas'),
        )

    def agregar_correccion(self, consulta_id: int, payload, usuario_id: int) -> CorreccionConsultaResponse:
        try:
            row = self.repository.agregar_correccion(consulta_id, payload, usuario_id)
        except ConsultaClinicaSqlError as exc:
            self._handle_sql_error(exc)
        return CorreccionConsultaResponse(
            id_correccion=row['IdCorreccion'],
            id_consulta=row['IdConsulta'],
            nota_correccion=row['NotaCorreccion'],
            motivo=row['Motivo'],
            creado_por=row['CreadoPor'],
            fecha_creacion=row['FechaCreacion'],
        )
