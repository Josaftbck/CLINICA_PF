from typing import Any

import pyodbc

from app.core.database import get_connection


class ConsultaClinicaSqlError(Exception):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


def _row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


def _raise_domain_error(exc: pyodbc.Error) -> None:
    message = ' '.join(str(arg) for arg in exc.args)
    known_codes = [
        'TURNO_NO_EXISTE',
        'TURNO_NO_VALIDO_PARA_CONSULTA',
        'CONSULTA_ABIERTA_EXISTENTE',
        'CONSULTA_NO_EXISTE',
        'CONSULTA_SIN_DIAGNOSTICO',
        'CONSULTA_CERRADA_INMUTABLE',
        'DIAGNOSTICO_NO_VALIDO',
        'MOTIVO_CORRECCION_REQUERIDO',
    ]
    for code in known_codes:
        if code in message:
            raise ConsultaClinicaSqlError(code) from exc
    raise exc


class ConsultaClinicaRepository:
    def abrir_consulta(self, payload) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC cli.sp_AbrirConsulta
                        @IdTurno = ?,
                        @IdMedico = ?,
                        @MotivoConsulta = ?,
                        @HallazgosClinicos = ?,
                        @Evaluacion = ?,
                        @PlanTratamiento = ?
                    """,
                    payload.id_turno,
                    payload.id_medico,
                    payload.motivo_consulta,
                    payload.hallazgos_clinicos,
                    payload.evaluacion,
                    payload.plan_tratamiento,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def cerrar_consulta(self, consulta_id: int, firma_usuario_id: int, firma_rol_id: int | None) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC cli.sp_CerrarConsulta
                        @IdConsulta = ?,
                        @FirmaUsuarioId = ?,
                        @FirmaRolId = ?
                    """,
                    consulta_id,
                    firma_usuario_id,
                    firma_rol_id,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def agregar_signos_vitales(self, consulta_id: int, payload) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC cli.sp_AgregarSignosVitales
                        @IdConsulta = ?,
                        @Temperatura = ?,
                        @FrecuenciaCardiaca = ?,
                        @FrecuenciaRespiratoria = ?,
                        @PresionSistolica = ?,
                        @PresionDiastolica = ?,
                        @SaturacionOxigeno = ?,
                        @PesoKg = ?,
                        @TallaM = ?
                    """,
                    consulta_id,
                    payload.temperatura,
                    payload.frecuencia_cardiaca,
                    payload.frecuencia_respiratoria,
                    payload.presion_sistolica,
                    payload.presion_diastolica,
                    payload.saturacion_oxigeno,
                    payload.peso_kg,
                    payload.talla_m,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def agregar_diagnostico(self, consulta_id: int, payload) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC cli.sp_AgregarDiagnosticoConsulta
                        @IdConsulta = ?,
                        @IdDiagnostico = ?,
                        @TipoDiagnostico = ?,
                        @Notas = ?
                    """,
                    consulta_id,
                    payload.id_diagnostico,
                    payload.tipo_diagnostico,
                    payload.notas,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def agregar_correccion(self, consulta_id: int, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC cli.sp_AgregarCorreccionConsulta
                        @IdConsulta = ?,
                        @NotaCorreccion = ?,
                        @Motivo = ?,
                        @CreadoPor = ?
                    """,
                    consulta_id,
                    payload.nota_correccion,
                    payload.motivo,
                    usuario_id,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)
