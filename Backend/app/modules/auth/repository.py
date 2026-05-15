from datetime import datetime
from typing import Any

from app.core.database import get_connection


def _row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


class AuthRepository:
    def login_usuario(self, usuario: str) -> dict[str, Any] | None:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute('EXEC seg.sp_LoginUsuario @Usuario = ?', usuario)
            row = cursor.fetchone()
            if row is None:
                return None
            return _row_to_dict(cursor, row)

    def registrar_sesion_usuario(
        self,
        *,
        id_usuario: int,
        jti_token: str,
        ip_address: str | None,
        user_agent: str | None,
        expira_en: datetime,
    ) -> int:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                EXEC seg.sp_RegistrarSesionUsuario
                    @IdUsuario = ?,
                    @JtiToken = ?,
                    @IpAddress = ?,
                    @UserAgent = ?,
                    @ExpiraEn = ?
                """,
                id_usuario,
                jti_token,
                ip_address,
                user_agent,
                expira_en.replace(tzinfo=None),
            )
            row = cursor.fetchone()
            connection.commit()
            return int(row[0])

    def obtener_usuario_por_sesion(self, *, id_usuario: int, jti_token: str) -> dict[str, Any] | None:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                EXEC seg.sp_ObtenerUsuarioActual
                    @IdUsuario = ?,
                    @JtiToken = ?
                """,
                id_usuario,
                jti_token,
            )
            row = cursor.fetchone()
            if row is None:
                return None
            return _row_to_dict(cursor, row)
