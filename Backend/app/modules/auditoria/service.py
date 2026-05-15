from app.modules.auditoria.repository import AuditoriaRepository
from app.modules.auditoria.schemas import AuditoriaResponse


class AuditoriaService:
    def __init__(self, repository: AuditoriaRepository | None = None):
        self.repository = repository or AuditoriaRepository()

    def listar_auditoria(
        self,
        nombre_entidad: str | None = None,
        id_entidad: str | None = None,
    ) -> list[AuditoriaResponse]:
        return [
            AuditoriaResponse(
                id_auditoria=row['IdAuditoria'],
                nombre_entidad=row['NombreEntidad'],
                id_entidad=row['IdEntidad'],
                accion=row['Accion'],
                id_usuario=row.get('IdUsuario'),
                id_rol=row.get('IdRol'),
                fecha_accion=row['FechaAccion'],
                antes_json=row.get('AntesJson'),
                despues_json=row.get('DespuesJson'),
                motivo=row.get('Motivo'),
            )
            for row in self.repository.listar_auditoria(nombre_entidad=nombre_entidad, id_entidad=id_entidad)
        ]
