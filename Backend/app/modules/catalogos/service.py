from app.modules.catalogos.repository import CatalogosRepository
from app.modules.catalogos.schemas import (
    DiagnosticoResponse,
    EspecialidadResponse,
    MedicamentoResponse,
    MedicoResponse,
    SedeResponse,
    ServicioResponse,
    TipoOrdenResponse,
)


class CatalogosService:
    def __init__(self, repository: CatalogosRepository | None = None):
        self.repository = repository or CatalogosRepository()

    def listar_sedes(self) -> list[SedeResponse]:
        return [
            SedeResponse(id_sede=row['IdSede'], codigo=row['Codigo'], nombre=row['Nombre'])
            for row in self.repository.listar_sedes()
        ]

    def listar_especialidades(self) -> list[EspecialidadResponse]:
        return [
            EspecialidadResponse(
                id_especialidad=row['IdEspecialidad'],
                codigo=row['Codigo'],
                nombre=row['Nombre'],
            )
            for row in self.repository.listar_especialidades()
        ]

    def listar_servicios(self, id_especialidad: int | None = None) -> list[ServicioResponse]:
        return [
            ServicioResponse(
                id_servicio=row['IdServicio'],
                id_especialidad=row['IdEspecialidad'],
                codigo=row['Codigo'],
                nombre=row['Nombre'],
                minutos_slot=row['MinutosSlot'],
                capacidad_default=row['CapacidadDefault'],
            )
            for row in self.repository.listar_servicios(id_especialidad)
        ]

    def listar_medicos(self) -> list[MedicoResponse]:
        return [
            MedicoResponse(
                id_medico=row['IdMedico'],
                id_usuario=row['IdUsuario'],
                id_especialidad=row['IdEspecialidad'],
                nombre=row['Nombre'],
                numero_colegiado=row['NumeroColegiado'],
            )
            for row in self.repository.listar_medicos()
        ]

    def listar_diagnosticos(self) -> list[DiagnosticoResponse]:
        return [
            DiagnosticoResponse(
                id_diagnostico=row['IdDiagnostico'],
                codigo=row['Codigo'],
                nombre=row['Nombre'],
            )
            for row in self.repository.listar_diagnosticos()
        ]

    def listar_medicamentos(self) -> list[MedicamentoResponse]:
        return [
            MedicamentoResponse(
                id_medicamento=row['IdMedicamento'],
                id_principio_activo=row['IdPrincipioActivo'],
                codigo=row['Codigo'],
                nombre=row['Nombre'],
                principio_activo=row['PrincipioActivo'],
                presentacion=row.get('Presentacion'),
            )
            for row in self.repository.listar_medicamentos()
        ]

    def listar_tipos_orden(self) -> list[TipoOrdenResponse]:
        return [
            TipoOrdenResponse(
                id_tipo_orden=row['IdTipoOrden'],
                codigo=row['Codigo'],
                nombre=row['Nombre'],
            )
            for row in self.repository.listar_tipos_orden()
        ]
