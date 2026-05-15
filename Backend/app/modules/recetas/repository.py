from typing import Any

import pyodbc

from app.core.database import get_connection


class RecetasSqlError(Exception):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


def _row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


def _raise_domain_error(exc: pyodbc.Error) -> None:
    message = ' '.join(str(arg) for arg in exc.args)
    known_codes = [
        'CONSULTA_NO_EXISTE',
        'CONSULTA_NO_CERRADA',
        'RECETA_NO_EXISTE',
        'MEDICAMENTO_NO_VALIDO',
        'ALERGIA_MEDICAMENTO',
        'PRINCIPIO_ACTIVO_DUPLICADO',
    ]
    for code in known_codes:
        if code in message:
            raise RecetasSqlError(code) from exc
    raise exc


class RecetasRepository:
    def crear_receta(self, payload) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute('EXEC rec.sp_CrearReceta @IdConsulta = ?', payload.id_consulta)
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def agregar_detalle(self, receta_id: int, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC rec.sp_AgregarDetalleReceta
                        @IdReceta = ?,
                        @IdMedicamento = ?,
                        @Dosis = ?,
                        @Frecuencia = ?,
                        @DuracionDias = ?,
                        @ViaAdministracion = ?,
                        @Notas = ?,
                        @JustificacionDuplicidad = ?,
                        @Usuario = ?
                    """,
                    receta_id,
                    payload.id_medicamento,
                    payload.dosis,
                    payload.frecuencia,
                    payload.duracion_dias,
                    payload.via_administracion,
                    payload.notas,
                    payload.justificacion_duplicidad,
                    usuario_id,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)
