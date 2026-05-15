from typing import Any

import pyodbc

from app.core.database import get_connection


class OrdenesSqlError(Exception):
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
        'TIPO_ORDEN_NO_VALIDO',
        'ORDEN_NO_EXISTE',
        'ESTADO_ORDEN_INVALIDO',
    ]
    for code in known_codes:
        if code in message:
            raise OrdenesSqlError(code) from exc
    raise exc


class OrdenesRepository:
    def crear_orden(self, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC ord.sp_CrearOrdenMedica
                        @IdConsulta = ?,
                        @IdTipoOrden = ?,
                        @RolResponsableId = ?,
                        @Notas = ?,
                        @Usuario = ?
                    """,
                    payload.id_consulta,
                    payload.id_tipo_orden,
                    payload.rol_responsable_id,
                    payload.notas,
                    usuario_id,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def agregar_detalle(self, orden_id: int, detalle) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC ord.sp_AgregarDetalleOrden
                        @IdOrden = ?,
                        @NombreEstudio = ?,
                        @Descripcion = ?
                    """,
                    orden_id,
                    detalle.nombre_estudio,
                    detalle.descripcion,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def cambiar_estado(self, orden_id: int, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC ord.sp_CambiarEstadoOrden
                        @IdOrden = ?,
                        @NuevoEstado = ?,
                        @CambiadoPor = ?,
                        @RolCambiadoPor = ?,
                        @Notas = ?
                    """,
                    orden_id,
                    payload.nuevo_estado,
                    usuario_id,
                    payload.rol_cambiado_por,
                    payload.notas,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)
