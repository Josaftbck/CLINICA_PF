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
    def listar_ordenes(self, estado: str | None = None) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT TOP (100)
                    o.IdOrden,
                    o.IdConsulta,
                    o.IdPaciente,
                    o.IdMedico,
                    o.IdTipoOrden,
                    t.Nombre AS TipoOrden,
                    o.Estado,
                    o.SolicitadaEn,
                    o.RolResponsableId,
                    o.Notas,
                    p.Nombres + ' ' + p.Apellidos AS Paciente,
                    u.NombreCompleto AS Medico
                FROM ord.OrdenesMedicas o
                INNER JOIN cat.TiposOrden t ON t.IdTipoOrden = o.IdTipoOrden
                INNER JOIN pac.Pacientes p ON p.IdPaciente = o.IdPaciente
                INNER JOIN cat.Medicos m ON m.IdMedico = o.IdMedico
                INNER JOIN seg.Usuarios u ON u.IdUsuario = m.IdUsuario
                WHERE (? IS NULL OR o.Estado = ?)
                ORDER BY o.SolicitadaEn DESC
                """,
                estado,
                estado,
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]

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
