from typing import Any

from fastapi import APIRouter, Depends, HTTPException

from app.core.database import get_connection
from app.core.security import decode_access_token, hash_password
from app.modules.common.crud import CrudConfig, CrudRepository, rows_to_dicts
from app.modules.common.schemas import EstadoActivoRequest, PasswordUpdateRequest

router = APIRouter(tags=['Usuarios y seguridad'])

usuarios_repo = CrudRepository(
    CrudConfig(
        table='seg.Usuarios',
        pk='IdUsuario',
        fields={
            'id_rol': 'IdRol',
            'usuario': 'Usuario',
            'hash_password': 'HashPassword',
            'nombre_completo': 'NombreCompleto',
            'correo': 'Correo',
            'telefono': 'Telefono',
            'activo': 'Activo',
        },
        searchable=('Usuario', 'NombreCompleto', 'Correo', 'Telefono'),
        order_by='NombreCompleto',
    )
)

roles_repo = CrudRepository(
    CrudConfig(
        table='seg.Roles',
        pk='IdRol',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'descripcion': 'Descripcion', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='Nombre',
    )
)

permisos_repo = CrudRepository(
    CrudConfig(
        table='seg.Permisos',
        pk='IdPermiso',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'modulo': 'Modulo', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre', 'Modulo'),
        order_by='Modulo, Nombre',
    )
)


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


def _payload_usuario(payload: dict[str, Any]) -> dict[str, Any]:
    data = dict(payload)
    password = data.pop('password', None)
    if password:
        data['hash_password'] = hash_password(password)
    return data


@router.get('/usuarios')
@router.get('/usuarios/')
def listar_usuarios(q: str | None = None, activo: bool | None = True, _: int = Depends(usuario_actual_id)):
    return usuarios_repo.list(q=q, activo=activo)


@router.get('/usuarios/{usuario_id}')
def obtener_usuario(usuario_id: int, _: int = Depends(usuario_actual_id)):
    return usuarios_repo.get(usuario_id)


@router.post('/usuarios')
@router.post('/usuarios/')
def crear_usuario(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    data = _payload_usuario(payload)
    if 'hash_password' not in data:
        raise HTTPException(status_code=400, detail='PASSWORD_REQUERIDO')
    return usuarios_repo.create(data)


@router.put('/usuarios/{usuario_id}')
def actualizar_usuario(usuario_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return usuarios_repo.update(usuario_id, _payload_usuario(payload))


@router.patch('/usuarios/{usuario_id}/estado')
def cambiar_estado_usuario(usuario_id: int, payload: EstadoActivoRequest, _: int = Depends(usuario_actual_id)):
    return usuarios_repo.set_active(usuario_id, payload.activo)


@router.patch('/usuarios/{usuario_id}/password')
def cambiar_password_usuario(usuario_id: int, payload: PasswordUpdateRequest, _: int = Depends(usuario_actual_id)):
    return usuarios_repo.update(usuario_id, {'hash_password': hash_password(payload.password)})


@router.get('/roles')
def listar_roles(q: str | None = None, activo: bool | None = True, _: int = Depends(usuario_actual_id)):
    return roles_repo.list(q=q, activo=activo)


@router.post('/roles')
def crear_rol(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return roles_repo.create(payload)


@router.put('/roles/{rol_id}')
def actualizar_rol(rol_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return roles_repo.update(rol_id, payload)


@router.patch('/roles/{rol_id}/estado')
def cambiar_estado_rol(rol_id: int, payload: EstadoActivoRequest, _: int = Depends(usuario_actual_id)):
    return roles_repo.set_active(rol_id, payload.activo)


@router.get('/permisos')
def listar_permisos(q: str | None = None, activo: bool | None = True, _: int = Depends(usuario_actual_id)):
    return permisos_repo.list(q=q, activo=activo)


@router.post('/permisos')
def crear_permiso(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return permisos_repo.create(payload)


@router.put('/permisos/{permiso_id}')
def actualizar_permiso(permiso_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return permisos_repo.update(permiso_id, payload)


@router.patch('/permisos/{permiso_id}/estado')
def cambiar_estado_permiso(permiso_id: int, payload: EstadoActivoRequest, _: int = Depends(usuario_actual_id)):
    return permisos_repo.set_active(permiso_id, payload.activo)


@router.post('/roles/{rol_id}/permisos')
def asignar_permiso(rol_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    id_permiso = payload.get('id_permiso') or payload.get('IdPermiso')
    if not id_permiso:
        raise HTTPException(status_code=400, detail='ID_PERMISO_REQUERIDO')

    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            INSERT INTO seg.RolPermiso (IdRol, IdPermiso)
            OUTPUT INSERTED.*
            VALUES (?, ?)
            """,
            rol_id,
            int(id_permiso),
        )
        row = cursor.fetchone()
        connection.commit()
        return dict(zip([column[0] for column in cursor.description], row))


@router.delete('/roles/{rol_id}/permisos/{permiso_id}')
def quitar_permiso(rol_id: int, permiso_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            DELETE FROM seg.RolPermiso
            OUTPUT DELETED.*
            WHERE IdRol = ? AND IdPermiso = ?
            """,
            rol_id,
            permiso_id,
        )
        row = cursor.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail='PERMISO_NO_ASIGNADO')
        connection.commit()
        return dict(zip([column[0] for column in cursor.description], row))


@router.get('/roles/{rol_id}/permisos')
def listar_permisos_rol(rol_id: int, _: int = Depends(usuario_actual_id)):
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT p.*
            FROM seg.RolPermiso rp
            INNER JOIN seg.Permisos p ON p.IdPermiso = rp.IdPermiso
            WHERE rp.IdRol = ?
            ORDER BY p.Modulo, p.Nombre
            """,
            rol_id,
        )
        return rows_to_dicts(cursor)
