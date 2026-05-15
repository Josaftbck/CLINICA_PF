from fastapi import HTTPException

from app.modules.citas.constants import SQL_ERROR_HTTP_STATUS
from app.modules.citas.repository import CitasRepository, CitasSqlError
from app.modules.citas.schemas import (
    CancelarCitaRequest,
    CitaDetalleResponse,
    CitaResponse,
    ConfirmarCitaRequest,
    ExpirarCitasResponse,
    OperacionCitaResponse,
    ReprogramarCitaRequest,
    ReprogramarCitaResponse,
    ReservarCitaRequest,
    PacienteCitaResponse,
    SlotDisponibleResponse,
)


def _cita_response(row: dict) -> CitaResponse:
    return CitaResponse(
        id_cita=row['IdCita'],
        codigo_cita=row['CodigoCita'],
        id_paciente=row['IdPaciente'],
        id_sede=row['IdSede'],
        id_servicio=row['IdServicio'],
        id_especialidad=row['IdEspecialidad'],
        id_medico=row['IdMedico'],
        id_slot=row['IdSlot'],
        estado=row['Estado'],
        expira_en=row.get('ExpiraEn'),
        id_cita_origen=row.get('IdCitaOrigen'),
    )


def _cita_detalle_response(row: dict) -> CitaDetalleResponse:
    return CitaDetalleResponse(
        id_cita=row['IdCita'],
        codigo_cita=row['CodigoCita'],
        id_paciente=row['IdPaciente'],
        paciente=row.get('Paciente'),
        id_sede=row['IdSede'],
        sede=row.get('Sede'),
        id_servicio=row['IdServicio'],
        servicio=row.get('Servicio'),
        id_especialidad=row['IdEspecialidad'],
        especialidad=row.get('Especialidad'),
        id_medico=row['IdMedico'],
        id_slot=row['IdSlot'],
        inicio_slot=row.get('InicioSlot'),
        fin_slot=row.get('FinSlot'),
        estado=row['Estado'],
        expira_en=row.get('ExpiraEn'),
        id_cita_origen=row.get('IdCitaOrigen'),
    )


def _slot_disponible_response(row: dict) -> SlotDisponibleResponse:
    return SlotDisponibleResponse(
        id_slot=row['IdSlot'],
        id_sede=row['IdSede'],
        sede=row['Sede'],
        id_servicio=row['IdServicio'],
        servicio=row['Servicio'],
        id_medico=row['IdMedico'],
        inicio_slot=row['InicioSlot'],
        fin_slot=row['FinSlot'],
        capacidad=row['Capacidad'],
        cupos_disponibles=row['CuposDisponibles'],
        estado=row['Estado'],
    )


class CitasService:
    def __init__(self, repository: CitasRepository | None = None):
        self.repository = repository or CitasRepository()

    def _handle_sql_error(self, exc: CitasSqlError) -> None:
        raise HTTPException(
            status_code=SQL_ERROR_HTTP_STATUS.get(exc.code, 400),
            detail=exc.code,
        ) from exc

    def listar_citas(self, estado: str | None = None, id_paciente: int | None = None) -> list[CitaDetalleResponse]:
        return [
            _cita_detalle_response(row)
            for row in self.repository.listar_citas(estado=estado, id_paciente=id_paciente)
        ]

    def obtener_cita(self, cita_id: int) -> CitaDetalleResponse:
        row = self.repository.obtener_cita(cita_id)
        if row is None:
            raise HTTPException(status_code=404, detail='CITA_NO_EXISTE')
        return _cita_detalle_response(row)

    def listar_slots_disponibles(
        self,
        id_sede: int | None = None,
        id_servicio: int | None = None,
        fecha: str | None = None,
    ) -> list[SlotDisponibleResponse]:
        return [
            _slot_disponible_response(row)
            for row in self.repository.listar_slots_disponibles(
                id_sede=id_sede,
                id_servicio=id_servicio,
                fecha=fecha,
            )
        ]

    def listar_pacientes_para_citas(self) -> list[PacienteCitaResponse]:
        return [
            PacienteCitaResponse(
                id_paciente=row['IdPaciente'],
                codigo_paciente=row['CodigoPaciente'],
                nombre_completo=row['NombreCompleto'],
            )
            for row in self.repository.listar_pacientes_para_citas()
        ]

    def reservar_cita(self, payload: ReservarCitaRequest, usuario_id: int) -> CitaResponse:
        try:
            return _cita_response(self.repository.reservar_cita(payload, usuario_id))
        except CitasSqlError as exc:
            self._handle_sql_error(exc)

    def confirmar_cita(
        self,
        cita_id: int,
        payload: ConfirmarCitaRequest,
        usuario_id: int,
    ) -> OperacionCitaResponse:
        try:
            row = self.repository.confirmar_cita(cita_id, usuario_id, payload.notas)
        except CitasSqlError as exc:
            self._handle_sql_error(exc)

        return OperacionCitaResponse(
            id_cita=row['IdCita'],
            estado=row['Estado'],
            mensaje='Cita confirmada',
        )

    def cancelar_cita(
        self,
        cita_id: int,
        payload: CancelarCitaRequest,
        usuario_id: int,
    ) -> OperacionCitaResponse:
        try:
            row = self.repository.cancelar_cita(cita_id, usuario_id, payload.motivo)
        except CitasSqlError as exc:
            self._handle_sql_error(exc)

        return OperacionCitaResponse(
            id_cita=row['IdCita'],
            estado=row['Estado'],
            mensaje='Cita cancelada',
        )

    def reprogramar_cita(
        self,
        cita_id: int,
        payload: ReprogramarCitaRequest,
        usuario_id: int,
    ) -> ReprogramarCitaResponse:
        try:
            row = self.repository.reprogramar_cita(cita_id, payload, usuario_id)
        except CitasSqlError as exc:
            self._handle_sql_error(exc)

        return ReprogramarCitaResponse(
            id_cita_original=row['IdCitaOriginal'],
            estado_original=row['EstadoOriginal'],
            cita_nueva=_cita_response(row),
        )

    def expirar_citas_pendientes(self, usuario_id: int) -> ExpirarCitasResponse:
        try:
            row = self.repository.expirar_citas_pendientes(usuario_id)
        except CitasSqlError as exc:
            self._handle_sql_error(exc)

        return ExpirarCitasResponse(citas_expiradas=row['CitasExpiradas'])
