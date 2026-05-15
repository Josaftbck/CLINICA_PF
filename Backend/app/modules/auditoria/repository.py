from typing import Any

from app.core.database import get_connection


def _row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


class AuditoriaRepository:
    def listar_auditoria(
        self,
        nombre_entidad: str | None = None,
        id_entidad: str | None = None,
    ) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT TOP (200)
                    IdAuditoria, NombreEntidad, IdEntidad, Accion,
                    IdUsuario, IdRol, FechaAccion, AntesJson, DespuesJson, Motivo
                FROM aud.Auditoria
                WHERE (? IS NULL OR NombreEntidad = ?)
                  AND (? IS NULL OR IdEntidad = ?)
                ORDER BY FechaAccion DESC, IdAuditoria DESC
                """,
                nombre_entidad,
                nombre_entidad,
                id_entidad,
                id_entidad,
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]
