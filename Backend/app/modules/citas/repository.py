from typing import Any

import pyodbc

from app.core.database import get_connection


class CitasSqlError(Exception):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


def _row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


def _raise_domain_error(exc: pyodbc.Error) -> None:
    message = ' '.join(str(arg) for arg in exc.args)
    known_codes = [
        'CITA_NO_EXISTE',
        'SLOT_NO_EXISTE',
        'SIN_CUPO',
        'IDEMPOTENCY_KEY_DUPLICADA',
        'ESTADO_INVALIDO_PARA_CONFIRMAR',
        'ESTADO_INVALIDO_PARA_CANCELAR',
        'ESTADO_INVALIDO_PARA_REPROGRAMAR',
        'VENTANA_REPROGRAMACION_CERRADA',
        'MAX_CITAS_CONFIRMADAS_POR_ESPECIALIDAD',
    ]
    for code in known_codes:
        if code in message:
            raise CitasSqlError(code) from exc
    raise exc


class CitasRepository:
    def listar_citas(self, estado: str | None = None, id_paciente: int | None = None) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT
                    c.IdCita,
                    c.CodigoCita,
                    c.IdPaciente,
                    CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
                    c.IdSede,
                    se.Nombre AS Sede,
                    c.IdServicio,
                    sv.Nombre AS Servicio,
                    c.IdEspecialidad,
                    esp.Nombre AS Especialidad,
                    c.IdMedico,
                    c.IdSlot,
                    sl.InicioSlot,
                    sl.FinSlot,
                    c.Estado,
                    c.ExpiraEn,
                    c.IdCitaOrigen
                FROM age.Citas c
                INNER JOIN pac.Pacientes p ON p.IdPaciente = c.IdPaciente
                INNER JOIN cat.Sedes se ON se.IdSede = c.IdSede
                INNER JOIN cat.Servicios sv ON sv.IdServicio = c.IdServicio
                INNER JOIN cat.Especialidades esp ON esp.IdEspecialidad = c.IdEspecialidad
                INNER JOIN age.SlotsCita sl ON sl.IdSlot = c.IdSlot
                WHERE (? IS NULL OR c.Estado = ?)
                  AND (? IS NULL OR c.IdPaciente = ?)
                ORDER BY c.SolicitadaEn DESC
                """,
                estado,
                estado,
                id_paciente,
                id_paciente,
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]

    def obtener_cita(self, cita_id: int) -> dict[str, Any] | None:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT
                    c.IdCita,
                    c.CodigoCita,
                    c.IdPaciente,
                    CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
                    c.IdSede,
                    se.Nombre AS Sede,
                    c.IdServicio,
                    sv.Nombre AS Servicio,
                    c.IdEspecialidad,
                    esp.Nombre AS Especialidad,
                    c.IdMedico,
                    c.IdSlot,
                    sl.InicioSlot,
                    sl.FinSlot,
                    c.Estado,
                    c.ExpiraEn,
                    c.IdCitaOrigen
                FROM age.Citas c
                INNER JOIN pac.Pacientes p ON p.IdPaciente = c.IdPaciente
                INNER JOIN cat.Sedes se ON se.IdSede = c.IdSede
                INNER JOIN cat.Servicios sv ON sv.IdServicio = c.IdServicio
                INNER JOIN cat.Especialidades esp ON esp.IdEspecialidad = c.IdEspecialidad
                INNER JOIN age.SlotsCita sl ON sl.IdSlot = c.IdSlot
                WHERE c.IdCita = ?
                """,
                cita_id,
            )
            row = cursor.fetchone()
            if row is None:
                return None
            return _row_to_dict(cursor, row)

    def listar_slots_disponibles(
        self,
        id_sede: int | None = None,
        id_servicio: int | None = None,
        fecha: str | None = None,
    ) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT
                    sl.IdSlot,
                    sl.IdSede,
                    se.Nombre AS Sede,
                    sl.IdServicio,
                    sv.Nombre AS Servicio,
                    sl.IdMedico,
                    sl.InicioSlot,
                    sl.FinSlot,
                    sl.Capacidad,
                    sl.Capacidad - sl.ConteoReservado - sl.ConteoConfirmado AS CuposDisponibles,
                    sl.Estado
                FROM age.SlotsCita sl
                INNER JOIN cat.Sedes se ON se.IdSede = sl.IdSede
                INNER JOIN cat.Servicios sv ON sv.IdServicio = sl.IdServicio
                WHERE sl.Estado = 'DISPONIBLE'
                  AND sl.Capacidad - sl.ConteoReservado - sl.ConteoConfirmado > 0
                  AND (? IS NULL OR sl.IdSede = ?)
                  AND (? IS NULL OR sl.IdServicio = ?)
                  AND (? IS NULL OR CAST(sl.InicioSlot AS DATE) = TRY_CAST(? AS DATE))
                ORDER BY sl.InicioSlot
                """,
                id_sede,
                id_sede,
                id_servicio,
                id_servicio,
                fecha,
                fecha,
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]

    def listar_pacientes_para_citas(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT TOP (200)
                    IdPaciente,
                    CodigoPaciente,
                    CONCAT(Nombres, ' ', Apellidos) AS NombreCompleto
                FROM pac.Pacientes
                WHERE Activo = 1
                ORDER BY Nombres, Apellidos
                """
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]

    def reservar_cita(self, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC age.sp_ReservarCita
                        @CodigoCita = ?,
                        @IdPaciente = ?,
                        @IdSede = ?,
                        @IdServicio = ?,
                        @IdEspecialidad = ?,
                        @IdMedico = ?,
                        @IdSlot = ?,
                        @Canal = ?,
                        @CreadaPor = ?,
                        @IdempotencyKey = ?
                    """,
                    payload.codigo_cita,
                    payload.id_paciente,
                    payload.id_sede,
                    payload.id_servicio,
                    payload.id_especialidad,
                    payload.id_medico,
                    payload.id_slot,
                    payload.canal,
                    payload.creada_por or usuario_id,
                    str(payload.idempotency_key) if payload.idempotency_key else None,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def confirmar_cita(self, cita_id: int, usuario_id: int, notas: str | None = None) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    'EXEC age.sp_ConfirmarCita @IdCita = ?, @Usuario = ?, @Notas = ?',
                    cita_id,
                    usuario_id,
                    notas,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def cancelar_cita(self, cita_id: int, usuario_id: int, motivo: str) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    'EXEC age.sp_CancelarCita @IdCita = ?, @Usuario = ?, @Motivo = ?',
                    cita_id,
                    usuario_id,
                    motivo,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def reprogramar_cita(self, cita_id: int, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC age.sp_ReprogramarCita
                        @IdCita = ?,
                        @CodigoCitaNueva = ?,
                        @IdSlotNuevo = ?,
                        @IdSede = ?,
                        @IdServicio = ?,
                        @IdEspecialidad = ?,
                        @IdMedico = ?,
                        @Canal = ?,
                        @Usuario = ?,
                        @Motivo = ?,
                        @IdempotencyKey = ?
                    """,
                    cita_id,
                    payload.codigo_cita,
                    payload.id_slot,
                    payload.id_sede,
                    payload.id_servicio,
                    payload.id_especialidad,
                    payload.id_medico,
                    payload.canal,
                    usuario_id,
                    payload.motivo,
                    str(payload.idempotency_key) if payload.idempotency_key else None,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def expirar_citas_pendientes(self, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute('EXEC age.sp_ExpirarCitasPendientes @Usuario = ?', usuario_id)
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)
