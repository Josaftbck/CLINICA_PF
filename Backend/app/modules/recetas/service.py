from fastapi import HTTPException

from app.modules.recetas.repository import RecetasRepository, RecetasSqlError
from app.modules.recetas.schemas import DetalleRecetaResponse, RecetaResponse


SQL_ERROR_HTTP_STATUS = {
    'CONSULTA_NO_EXISTE': 404,
    'CONSULTA_NO_CERRADA': 422,
    'RECETA_NO_EXISTE': 404,
    'MEDICAMENTO_NO_VALIDO': 422,
    'ALERGIA_MEDICAMENTO': 422,
    'PRINCIPIO_ACTIVO_DUPLICADO': 422,
}


class RecetasService:
    def __init__(self, repository: RecetasRepository | None = None):
        self.repository = repository or RecetasRepository()

    def _handle_sql_error(self, exc: RecetasSqlError) -> None:
        raise HTTPException(status_code=SQL_ERROR_HTTP_STATUS.get(exc.code, 400), detail=exc.code) from exc

    def crear_receta(self, payload) -> RecetaResponse:
        try:
            row = self.repository.crear_receta(payload)
        except RecetasSqlError as exc:
            self._handle_sql_error(exc)
        return RecetaResponse(
            id_receta=row['IdReceta'],
            id_consulta=row['IdConsulta'],
            id_paciente=row['IdPaciente'],
            id_medico=row['IdMedico'],
            emitida_en=row['EmitidaEn'],
            estado=row['Estado'],
        )

    def agregar_detalle(self, receta_id: int, payload, usuario_id: int) -> DetalleRecetaResponse:
        try:
            row = self.repository.agregar_detalle(receta_id, payload, usuario_id)
        except RecetasSqlError as exc:
            self._handle_sql_error(exc)
        return DetalleRecetaResponse(
            id_detalle_receta=row['IdDetalleReceta'],
            id_receta=row['IdReceta'],
            id_medicamento=row['IdMedicamento'],
            medicamento=row['Medicamento'],
            id_principio_activo=row['IdPrincipioActivo'],
            principio_activo=row['PrincipioActivo'],
            dosis=row['Dosis'],
            frecuencia=row['Frecuencia'],
            duracion_dias=row['DuracionDias'],
            via_administracion=row.get('ViaAdministracion'),
            notas=row.get('Notas'),
            justificacion_duplicidad=row.get('JustificacionDuplicidad'),
        )
