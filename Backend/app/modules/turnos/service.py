from fastapi import HTTPException

from app.modules.turnos.repository import TurnosRepository, TurnosSqlError
from app.modules.turnos.schemas import (
    FinalizarTurnoRequest,
    GenerarTurnoRequest,
    LlamarSiguienteTurnoRequest,
    OperacionTurnoResponse,
    PantallaColaResponse,
    PantallaTurnoItem,
    PrioridadTurnoResponse,
    TurnoResponse,
)


SQL_ERROR_HTTP_STATUS = {
    'TICKET_DUPLICADO': 409,
    'TURNO_DUPLICADO': 409,
    'IDEMPOTENCY_KEY_DUPLICADA': 409,
    'NUMERO_TURNO_DUPLICADO': 409,
    'CITA_NO_EXISTE': 404,
    'CITA_NO_CONFIRMADA': 409,
    'CITA_NO_COINCIDE_CON_TURNO': 422,
    'PRIORIDAD_NO_VALIDA': 422,
    'TURNO_ESPECIAL_REQUIERE_AUTORIZACION': 422,
    'CUOTA_ESPECIAL_AGOTADA': 409,
    'TURNO_EN_ATENCION_EXISTENTE': 409,
    'TURNO_YA_TOMADO': 409,
    'TURNO_NO_EXISTE': 404,
    'ESTADO_INVALIDO_PARA_FINALIZAR': 409,
}


def _turno_response(row: dict) -> TurnoResponse:
    return TurnoResponse(
        id_turno=row['IdTurno'],
        numero_turno=row['NumeroTurno'],
        id_cita=row.get('IdCita'),
        id_paciente=row['IdPaciente'],
        paciente=row.get('Paciente'),
        id_sede=row['IdSede'],
        sede=row.get('Sede'),
        id_servicio=row['IdServicio'],
        servicio=row.get('Servicio'),
        id_estacion=row.get('IdEstacion'),
        estacion=row.get('Estacion'),
        id_prioridad=row['IdPrioridad'],
        prioridad=row.get('Prioridad'),
        estado=row['Estado'],
        emitido_en=row['EmitidoEn'],
        llamado_en=row.get('LlamadoEn'),
        en_atencion_en=row.get('EnAtencionEn'),
        finalizado_en=row.get('FinalizadoEn'),
        no_show_en=row.get('NoShowEn'),
    )


def _pantalla_item(row: dict) -> PantallaTurnoItem:
    return PantallaTurnoItem(
        id_turno=row['IdTurno'],
        numero_turno=row['NumeroTurno'],
        estado=row['Estado'],
        id_sede=row['IdSede'],
        sede=row['Sede'],
        id_servicio=row['IdServicio'],
        servicio=row['Servicio'],
        id_estacion=row.get('IdEstacion'),
        estacion=row.get('Estacion'),
        prioridad=row['Prioridad'],
        llamado_en=row.get('LlamadoEn'),
        emitido_en=row.get('EmitidoEn'),
        orden_prioridad=row.get('OrdenPrioridad'),
    )


class TurnosService:
    def __init__(self, repository: TurnosRepository | None = None):
        self.repository = repository or TurnosRepository()

    def _handle_sql_error(self, exc: TurnosSqlError) -> None:
        raise HTTPException(
            status_code=SQL_ERROR_HTTP_STATUS.get(exc.code, 400),
            detail=exc.code,
        ) from exc

    def listar_prioridades(self) -> list[PrioridadTurnoResponse]:
        return [
            PrioridadTurnoResponse(
                id_prioridad=row['IdPrioridad'],
                codigo=row['Codigo'],
                nombre=row['Nombre'],
                orden_prioridad=row['OrdenPrioridad'],
                es_especial=bool(row['EsEspecial']),
            )
            for row in self.repository.listar_prioridades()
        ]

    def listar_turnos(
        self,
        estado: str | None = None,
        id_sede: int | None = None,
        id_servicio: int | None = None,
    ) -> list[TurnoResponse]:
        return [
            _turno_response(row)
            for row in self.repository.listar_turnos(
                estado=estado,
                id_sede=id_sede,
                id_servicio=id_servicio,
            )
        ]

    def generar_turno(self, payload: GenerarTurnoRequest, usuario_id: int) -> TurnoResponse:
        try:
            return _turno_response(self.repository.generar_turno(payload, usuario_id))
        except TurnosSqlError as exc:
            self._handle_sql_error(exc)

    def llamar_siguiente(self, payload: LlamarSiguienteTurnoRequest, usuario_id: int) -> TurnoResponse:
        try:
            row = self.repository.llamar_siguiente(payload, usuario_id)
        except TurnosSqlError as exc:
            self._handle_sql_error(exc)

        if row is None:
            raise HTTPException(status_code=404, detail='COLA_SIN_TURNOS')
        return _turno_response(row)

    def finalizar_turno(
        self,
        turno_id: int,
        payload: FinalizarTurnoRequest,
        usuario_id: int,
    ) -> OperacionTurnoResponse:
        try:
            row = self.repository.finalizar_turno(turno_id, payload.estado_final, usuario_id, payload.notas)
        except TurnosSqlError as exc:
            self._handle_sql_error(exc)

        return OperacionTurnoResponse(
            id_turno=row['IdTurno'],
            estado=row['Estado'],
            mensaje='Turno actualizado',
        )

    def obtener_pantalla_cola(
        self,
        id_sede: int,
        id_servicio: int,
        id_estacion: int | None = None,
    ) -> PantallaColaResponse:
        data = self.repository.obtener_pantalla_cola(
            id_sede=id_sede,
            id_servicio=id_servicio,
            id_estacion=id_estacion,
        )
        return PantallaColaResponse(
            actual=_pantalla_item(data['actual']) if data['actual'] else None,
            proximos=[_pantalla_item(row) for row in data['proximos']],
        )
