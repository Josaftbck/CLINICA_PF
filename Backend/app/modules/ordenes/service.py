from fastapi import HTTPException

from app.modules.ordenes.repository import OrdenesRepository, OrdenesSqlError
from app.modules.ordenes.schemas import DetalleOrdenResponse, OrdenResponse


SQL_ERROR_HTTP_STATUS = {
    'CONSULTA_NO_EXISTE': 404,
    'CONSULTA_NO_CERRADA': 422,
    'TIPO_ORDEN_NO_VALIDO': 422,
    'ORDEN_NO_EXISTE': 404,
    'ESTADO_ORDEN_INVALIDO': 422,
}


def _orden_response(row: dict) -> OrdenResponse:
    return OrdenResponse(
        id_orden=row['IdOrden'],
        id_consulta=row['IdConsulta'],
        id_paciente=row['IdPaciente'],
        id_medico=row['IdMedico'],
        id_tipo_orden=row['IdTipoOrden'],
        tipo_orden=row['TipoOrden'],
        estado=row['Estado'],
        solicitada_en=row['SolicitadaEn'],
        rol_responsable_id=row.get('RolResponsableId'),
        notas=row.get('Notas'),
        paciente=row.get('Paciente'),
        medico=row.get('Medico'),
    )


class OrdenesService:
    def __init__(self, repository: OrdenesRepository | None = None):
        self.repository = repository or OrdenesRepository()

    def _handle_sql_error(self, exc: OrdenesSqlError) -> None:
        raise HTTPException(status_code=SQL_ERROR_HTTP_STATUS.get(exc.code, 400), detail=exc.code) from exc

    def crear_orden(self, payload, usuario_id: int) -> OrdenResponse:
        try:
            orden = _orden_response(self.repository.crear_orden(payload, usuario_id))
            for detalle in payload.detalles:
                self.repository.agregar_detalle(orden.id_orden, detalle)
            return orden
        except OrdenesSqlError as exc:
            self._handle_sql_error(exc)

    def listar_ordenes(self, estado: str | None = None) -> list[OrdenResponse]:
        return [_orden_response(row) for row in self.repository.listar_ordenes(estado=estado)]

    def agregar_detalle(self, orden_id: int, payload) -> DetalleOrdenResponse:
        try:
            row = self.repository.agregar_detalle(orden_id, payload)
        except OrdenesSqlError as exc:
            self._handle_sql_error(exc)
        return DetalleOrdenResponse(
            id_detalle_orden=row['IdDetalleOrden'],
            id_orden=row['IdOrden'],
            nombre_estudio=row['NombreEstudio'],
            descripcion=row.get('Descripcion'),
        )

    def cambiar_estado(self, orden_id: int, payload, usuario_id: int) -> OrdenResponse:
        try:
            return _orden_response(self.repository.cambiar_estado(orden_id, payload, usuario_id))
        except OrdenesSqlError as exc:
            self._handle_sql_error(exc)
