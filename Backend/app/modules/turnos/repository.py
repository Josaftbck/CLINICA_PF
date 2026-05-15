from typing import Any

import pyodbc

from app.core.database import get_connection


class TurnosSqlError(Exception):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


def _row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


def _raise_domain_error(exc: pyodbc.Error) -> None:
    message = ' '.join(str(arg) for arg in exc.args)
    known_codes = [
        'TICKET_DUPLICADO',
        'TURNO_DUPLICADO',
        'IDEMPOTENCY_KEY_DUPLICADA',
        'NUMERO_TURNO_DUPLICADO',
        'CITA_NO_EXISTE',
        'CITA_NO_CONFIRMADA',
        'CITA_NO_COINCIDE_CON_TURNO',
        'PRIORIDAD_NO_VALIDA',
        'TURNO_ESPECIAL_REQUIERE_AUTORIZACION',
        'CUOTA_ESPECIAL_AGOTADA',
        'TURNO_EN_ATENCION_EXISTENTE',
        'TURNO_YA_TOMADO',
        'TURNO_NO_EXISTE',
        'ESTADO_INVALIDO_PARA_FINALIZAR',
    ]
    for code in known_codes:
        if code in message:
            raise TurnosSqlError(code) from exc
    if 'UX_TurnoActivoPorCita' in message:
        raise TurnosSqlError('TICKET_DUPLICADO') from exc
    raise exc


class TurnosRepository:
    def listar_prioridades(self) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdPrioridad, Codigo, Nombre, OrdenPrioridad, EsEspecial
                FROM cat.PrioridadesTurno
                WHERE Activo = 1
                ORDER BY OrdenPrioridad, Nombre
                """
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]

    def listar_turnos(
        self,
        estado: str | None = None,
        id_sede: int | None = None,
        id_servicio: int | None = None,
    ) -> list[dict[str, Any]]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT TOP (200)
                    t.IdTurno,
                    t.NumeroTurno,
                    t.IdCita,
                    t.IdPaciente,
                    CONCAT(p.Nombres, ' ', p.Apellidos) AS Paciente,
                    t.IdSede,
                    se.Nombre AS Sede,
                    t.IdServicio,
                    sv.Nombre AS Servicio,
                    t.IdEstacion,
                    es.Nombre AS Estacion,
                    t.IdPrioridad,
                    pr.Nombre AS Prioridad,
                    t.Estado,
                    t.EmitidoEn,
                    t.LlamadoEn,
                    t.EnAtencionEn,
                    t.FinalizadoEn,
                    t.NoShowEn
                FROM tur.Turnos t
                INNER JOIN pac.Pacientes p ON p.IdPaciente = t.IdPaciente
                INNER JOIN cat.Sedes se ON se.IdSede = t.IdSede
                INNER JOIN cat.Servicios sv ON sv.IdServicio = t.IdServicio
                INNER JOIN cat.PrioridadesTurno pr ON pr.IdPrioridad = t.IdPrioridad
                LEFT JOIN cat.Estaciones es ON es.IdEstacion = t.IdEstacion
                WHERE (? IS NULL OR t.Estado = ?)
                  AND (? IS NULL OR t.IdSede = ?)
                  AND (? IS NULL OR t.IdServicio = ?)
                ORDER BY t.EmitidoEn DESC
                """,
                estado,
                estado,
                id_sede,
                id_sede,
                id_servicio,
                id_servicio,
            )
            return [_row_to_dict(cursor, row) for row in cursor.fetchall()]

    def generar_turno(self, payload, usuario_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC tur.sp_GenerarTurno
                        @NumeroTurno = ?,
                        @IdCita = ?,
                        @IdPaciente = ?,
                        @IdSede = ?,
                        @IdServicio = ?,
                        @IdEstacion = ?,
                        @IdPrioridad = ?,
                        @Usuario = ?,
                        @AutorizadoEspecialPor = ?,
                        @MotivoEspecial = ?,
                        @IdempotencyKey = ?
                    """,
                    payload.numero_turno,
                    payload.id_cita,
                    payload.id_paciente,
                    payload.id_sede,
                    payload.id_servicio,
                    payload.id_estacion,
                    payload.id_prioridad,
                    usuario_id,
                    payload.autorizado_especial_por,
                    payload.motivo_especial,
                    str(payload.idempotency_key) if payload.idempotency_key else None,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def llamar_siguiente(self, payload, usuario_id: int) -> dict[str, Any] | None:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC tur.sp_LlamarSiguienteTurno
                        @IdSede = ?,
                        @IdServicio = ?,
                        @IdEstacion = ?,
                        @Usuario = ?
                    """,
                    payload.id_sede,
                    payload.id_servicio,
                    payload.id_estacion,
                    usuario_id,
                )
                row = cursor.fetchone()
                connection.commit()
                if row is None:
                    return None
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def finalizar_turno(self, turno_id: int, estado_final: str, usuario_id: int, notas: str | None) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    """
                    EXEC tur.sp_FinalizarTurno
                        @IdTurno = ?,
                        @EstadoFinal = ?,
                        @Usuario = ?,
                        @Notas = ?
                    """,
                    turno_id,
                    estado_final,
                    usuario_id,
                    notas,
                )
                row = cursor.fetchone()
                connection.commit()
                return _row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                _raise_domain_error(exc)

    def obtener_pantalla_cola(
        self,
        id_sede: int,
        id_servicio: int,
        id_estacion: int | None = None,
    ) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                EXEC tur.sp_ObtenerPantallaCola
                    @IdSede = ?,
                    @IdServicio = ?,
                    @IdEstacion = ?
                """,
                id_sede,
                id_servicio,
                id_estacion,
            )
            actual_row = cursor.fetchone()
            actual = _row_to_dict(cursor, actual_row) if actual_row else None

            proximos: list[dict[str, Any]] = []
            if cursor.nextset():
                proximos = [_row_to_dict(cursor, row) for row in cursor.fetchall()]

            return {'actual': actual, 'proximos': proximos}
