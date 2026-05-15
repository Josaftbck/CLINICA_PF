from typing import Any

from app.core.database import get_connection


def _rows_to_dicts(cursor) -> list[dict[str, Any]]:
    columns = [column[0] for column in cursor.description]
    return [dict(zip(columns, row)) for row in cursor.fetchall()]


class CatalogosRepository:
    def listar_sedes(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdSede, Codigo, Nombre
                FROM cat.Sedes
                WHERE Activo = 1
                ORDER BY Nombre
                """
            )
            return _rows_to_dicts(cursor)

    def listar_especialidades(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdEspecialidad, Codigo, Nombre
                FROM cat.Especialidades
                WHERE Activo = 1
                ORDER BY Nombre
                """
            )
            return _rows_to_dicts(cursor)

    def listar_servicios(self, id_especialidad: int | None = None) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdServicio, IdEspecialidad, Codigo, Nombre, MinutosSlot, CapacidadDefault
                FROM cat.Servicios
                WHERE Activo = 1
                  AND (? IS NULL OR IdEspecialidad = ?)
                ORDER BY Nombre
                """,
                id_especialidad,
                id_especialidad,
            )
            return _rows_to_dicts(cursor)

    def listar_medicos(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT
                    m.IdMedico,
                    m.IdUsuario,
                    m.IdEspecialidad,
                    u.NombreCompleto AS Nombre,
                    m.NumeroColegiado
                FROM cat.Medicos m
                INNER JOIN seg.Usuarios u ON u.IdUsuario = m.IdUsuario
                WHERE m.Activo = 1
                  AND u.Activo = 1
                ORDER BY u.NombreCompleto
                """
            )
            return _rows_to_dicts(cursor)

    def listar_diagnosticos(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdDiagnostico, Codigo, Nombre
                FROM cat.Diagnosticos
                WHERE Activo = 1
                ORDER BY Codigo, Nombre
                """
            )
            return _rows_to_dicts(cursor)

    def listar_medicamentos(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT
                    m.IdMedicamento,
                    m.IdPrincipioActivo,
                    m.Codigo,
                    m.Nombre,
                    pa.Nombre AS PrincipioActivo,
                    m.Presentacion
                FROM cat.Medicamentos m
                INNER JOIN cat.PrincipiosActivos pa ON pa.IdPrincipioActivo = m.IdPrincipioActivo
                WHERE m.Activo = 1
                  AND pa.Activo = 1
                ORDER BY m.Nombre
                """
            )
            return _rows_to_dicts(cursor)

    def listar_tipos_orden(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdTipoOrden, Codigo, Nombre
                FROM cat.TiposOrden
                WHERE Activo = 1
                ORDER BY Nombre
                """
            )
            return _rows_to_dicts(cursor)
