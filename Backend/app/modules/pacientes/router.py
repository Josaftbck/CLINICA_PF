from typing import Any
from uuid import uuid4

from fastapi import APIRouter, Depends

from app.core.database import get_connection
from app.core.security import decode_access_token
from app.modules.common.crud import CrudConfig, CrudRepository, rows_to_dicts
from app.modules.common.schemas import EstadoActivoRequest

router = APIRouter(prefix='/pacientes', tags=['Pacientes'])

pacientes_repo = CrudRepository(
    CrudConfig(
        table='pac.Pacientes',
        pk='IdPaciente',
        fields={
            'codigo_paciente': 'CodigoPaciente',
            'dpi_o_documento': 'DPIoDocumento',
            'nombres': 'Nombres',
            'apellidos': 'Apellidos',
            'fecha_nacimiento': 'FechaNacimiento',
            'sexo': 'Sexo',
            'telefono': 'Telefono',
            'correo': 'Correo',
            'direccion': 'Direccion',
            'es_embarazada': 'EsEmbarazada',
            'tiene_discapacidad': 'TieneDiscapacidad',
            'es_adulto_mayor': 'EsAdultoMayor',
            'activo': 'Activo',
        },
        searchable=('CodigoPaciente', 'DPIoDocumento', 'Nombres', 'Apellidos', 'Telefono', 'Correo'),
        order_by='FechaCreacion DESC',
    )
)

contactos_repo = CrudRepository(
    CrudConfig(
        table='pac.ContactosPaciente',
        pk='IdContacto',
        fields={
            'id_paciente': 'IdPaciente',
            'nombre_contacto': 'NombreContacto',
            'parentesco': 'Parentesco',
            'telefono': 'Telefono',
            'correo': 'Correo',
        },
        active_column=None,
        order_by='IdContacto DESC',
    )
)

alergias_repo = CrudRepository(
    CrudConfig(
        table='pac.AlergiasPaciente',
        pk='IdAlergiaPaciente',
        fields={
            'id_paciente': 'IdPaciente',
            'id_medicamento': 'IdMedicamento',
            'id_principio_activo': 'IdPrincipioActivo',
            'severidad': 'Severidad',
            'notas': 'Notas',
            'registrado_por': 'RegistradoPor',
        },
        active_column=None,
        order_by='FechaRegistro DESC',
    )
)


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


@router.get('')
@router.get('/')
def listar_pacientes(q: str | None = None, activo: bool | None = True, _: int = Depends(usuario_actual_id)):
    return pacientes_repo.list(q=q, activo=activo)


@router.get('/{paciente_id}')
def obtener_paciente(paciente_id: int, _: int = Depends(usuario_actual_id)):
    return pacientes_repo.get(paciente_id)


@router.post('')
@router.post('/')
def crear_paciente(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    if not payload.get('codigo_paciente') and not payload.get('CodigoPaciente'):
        payload = {**payload, 'codigo_paciente': _generar_codigo_paciente()}
    return pacientes_repo.create(payload)


@router.put('/{paciente_id}')
def actualizar_paciente(paciente_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return pacientes_repo.update(paciente_id, payload)


@router.patch('/{paciente_id}/estado')
def cambiar_estado_paciente(paciente_id: int, payload: EstadoActivoRequest, _: int = Depends(usuario_actual_id)):
    return pacientes_repo.set_active(paciente_id, payload.activo)


@router.get('/{paciente_id}/contactos')
def listar_contactos(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            'SELECT * FROM pac.ContactosPaciente WHERE IdPaciente = ? ORDER BY IdContacto DESC',
            paciente_id,
        )
        return rows_to_dicts(cursor)


@router.post('/{paciente_id}/contactos')
def crear_contacto(paciente_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    payload = {**payload, 'id_paciente': paciente_id}
    return contactos_repo.create(payload)


@router.put('/contactos/{contacto_id}')
def actualizar_contacto(contacto_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return contactos_repo.update(contacto_id, payload)


@router.delete('/contactos/{contacto_id}')
def eliminar_contacto(contacto_id: int, _: int = Depends(usuario_actual_id)):
    return contactos_repo.delete(contacto_id)


@router.get('/{paciente_id}/alergias')
def listar_alergias(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT
                a.*,
                m.Nombre AS Medicamento,
                pa.Nombre AS PrincipioActivo
            FROM pac.AlergiasPaciente a
            LEFT JOIN cat.Medicamentos m ON m.IdMedicamento = a.IdMedicamento
            LEFT JOIN cat.PrincipiosActivos pa ON pa.IdPrincipioActivo = a.IdPrincipioActivo
            WHERE a.IdPaciente = ?
            ORDER BY a.FechaRegistro DESC
            """,
            paciente_id,
        )
        return rows_to_dicts(cursor)


@router.post('/{paciente_id}/alergias')
def crear_alergia(paciente_id: int, payload: dict[str, Any], usuario_id: int = Depends(usuario_actual_id)):
    payload = {**payload, 'id_paciente': paciente_id, 'registrado_por': payload.get('registrado_por') or usuario_id}
    return alergias_repo.create(payload)


@router.put('/alergias/{alergia_id}')
def actualizar_alergia(alergia_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return alergias_repo.update(alergia_id, payload)


@router.delete('/alergias/{alergia_id}')
def eliminar_alergia(alergia_id: int, _: int = Depends(usuario_actual_id)):
    return alergias_repo.delete(alergia_id)


@router.get('/{paciente_id}/citas')
def historial_citas(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute('SELECT * FROM age.Citas WHERE IdPaciente = ? ORDER BY SolicitadaEn DESC', paciente_id)
        return rows_to_dicts(cursor)


@router.get('/{paciente_id}/turnos')
def historial_turnos(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute('SELECT * FROM tur.Turnos WHERE IdPaciente = ? ORDER BY EmitidoEn DESC', paciente_id)
        return rows_to_dicts(cursor)


@router.get('/{paciente_id}/recetas')
def historial_recetas(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute('SELECT * FROM rec.Recetas WHERE IdPaciente = ? ORDER BY EmitidaEn DESC', paciente_id)
        return rows_to_dicts(cursor)


@router.get('/{paciente_id}/ordenes')
def historial_ordenes(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute('SELECT * FROM ord.OrdenesMedicas WHERE IdPaciente = ? ORDER BY SolicitadaEn DESC', paciente_id)
        return rows_to_dicts(cursor)


@router.get('/{paciente_id}/historial-clinico')
def historial_clinico(paciente_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT
                c.IdConsulta,
                c.IdTurno,
                c.IdCita,
                c.AbiertaEn,
                c.CerradaEn,
                c.Estado,
                c.MotivoConsulta,
                c.HallazgosClinicos,
                c.Evaluacion,
                c.PlanTratamiento,
                u.NombreCompleto AS Medico
            FROM cli.ConsultasClinicas c
            INNER JOIN cat.Medicos m ON m.IdMedico = c.IdMedico
            INNER JOIN seg.Usuarios u ON u.IdUsuario = m.IdUsuario
            WHERE c.IdPaciente = ?
            ORDER BY c.AbiertaEn DESC
            """,
            paciente_id,
        )
        return rows_to_dicts(cursor)


def _generar_codigo_paciente() -> str:
    return f'PAC-{uuid4().hex[:8].upper()}'
