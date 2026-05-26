from fastapi import APIRouter, Depends, HTTPException
from uuid import uuid4

from app.core.security import decode_access_token
from app.modules.common.crud import CrudConfig, CrudRepository
from app.modules.common.schemas import EstadoActivoRequest
from app.modules.catalogos.schemas import (
    DiagnosticoResponse,
    EspecialidadResponse,
    MedicamentoResponse,
    MedicoResponse,
    SedeResponse,
    ServicioResponse,
    TipoOrdenResponse,
)
from app.modules.catalogos.service import CatalogosService

router = APIRouter(prefix='/catalogos', tags=['Catalogos'])
catalogos_service = CatalogosService()

CRUDS = {
    'sedes': CrudRepository(CrudConfig(
        table='cat.Sedes',
        pk='IdSede',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'direccion': 'Direccion', 'telefono': 'Telefono', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='Nombre',
    )),
    'especialidades': CrudRepository(CrudConfig(
        table='cat.Especialidades',
        pk='IdEspecialidad',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='Nombre',
    )),
    'servicios': CrudRepository(CrudConfig(
        table='cat.Servicios',
        pk='IdServicio',
        fields={
            'id_especialidad': 'IdEspecialidad',
            'codigo': 'Codigo',
            'nombre': 'Nombre',
            'minutos_slot': 'MinutosSlot',
            'capacidad_default': 'CapacidadDefault',
            'requiere_confirmacion': 'RequiereConfirmacion',
            'activo': 'Activo',
        },
        searchable=('Codigo', 'Nombre'),
        order_by='Nombre',
    )),
    'medicos': CrudRepository(CrudConfig(
        table='cat.Medicos',
        pk='IdMedico',
        fields={'id_usuario': 'IdUsuario', 'id_especialidad': 'IdEspecialidad', 'numero_colegiado': 'NumeroColegiado', 'activo': 'Activo'},
        searchable=('NumeroColegiado',),
        order_by='IdMedico DESC',
    )),
    'estaciones': CrudRepository(CrudConfig(
        table='cat.Estaciones',
        pk='IdEstacion',
        fields={'id_sede': 'IdSede', 'id_servicio': 'IdServicio', 'nombre': 'Nombre', 'tipo': 'Tipo', 'activo': 'Activo'},
        searchable=('Nombre', 'Tipo'),
        order_by='Nombre',
    )),
    'prioridades-turno': CrudRepository(CrudConfig(
        table='cat.PrioridadesTurno',
        pk='IdPrioridad',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'orden_prioridad': 'OrdenPrioridad', 'es_especial': 'EsEspecial', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='OrdenPrioridad, Nombre',
    )),
    'tipos-orden': CrudRepository(CrudConfig(
        table='cat.TiposOrden',
        pk='IdTipoOrden',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='Nombre',
    )),
    'principios-activos': CrudRepository(CrudConfig(
        table='cat.PrincipiosActivos',
        pk='IdPrincipioActivo',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='Nombre',
    )),
    'medicamentos': CrudRepository(CrudConfig(
        table='cat.Medicamentos',
        pk='IdMedicamento',
        fields={'id_principio_activo': 'IdPrincipioActivo', 'codigo': 'Codigo', 'nombre': 'Nombre', 'presentacion': 'Presentacion', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre', 'Presentacion'),
        order_by='Nombre',
    )),
    'diagnosticos': CrudRepository(CrudConfig(
        table='cat.Diagnosticos',
        pk='IdDiagnostico',
        fields={'codigo': 'Codigo', 'nombre': 'Nombre', 'activo': 'Activo'},
        searchable=('Codigo', 'Nombre'),
        order_by='Codigo, Nombre',
    )),
}

CATALOG_PREFIXES = {
    'sedes': 'SED',
    'especialidades': 'ESP',
    'servicios': 'SER',
    'prioridades-turno': 'PRI',
    'tipos-orden': 'ORD',
    'principios-activos': 'PA',
    'medicamentos': 'MED',
    'diagnosticos': 'DX',
}


def require_auth(token_payload: dict = Depends(decode_access_token)) -> dict:
    return token_payload


def get_crud(catalogo: str) -> CrudRepository:
    if catalogo not in CRUDS:
        raise HTTPException(status_code=404, detail='CATALOGO_NO_EXISTE')
    return CRUDS[catalogo]

@router.get('/health')
def health_catalogos():
    return {'message': 'catalogos ok'}


@router.get('/sedes', response_model=list[SedeResponse])
def listar_sedes(_: dict = Depends(require_auth)):
    return catalogos_service.listar_sedes()


@router.get('/especialidades', response_model=list[EspecialidadResponse])
def listar_especialidades(_: dict = Depends(require_auth)):
    return catalogos_service.listar_especialidades()


@router.get('/servicios', response_model=list[ServicioResponse])
def listar_servicios(
    id_especialidad: int | None = None,
    _: dict = Depends(require_auth),
):
    return catalogos_service.listar_servicios(id_especialidad)


@router.get('/medicos', response_model=list[MedicoResponse])
def listar_medicos(_: dict = Depends(require_auth)):
    return catalogos_service.listar_medicos()


@router.get('/diagnosticos', response_model=list[DiagnosticoResponse])
def listar_diagnosticos(_: dict = Depends(require_auth)):
    return catalogos_service.listar_diagnosticos()


@router.get('/medicamentos', response_model=list[MedicamentoResponse])
def listar_medicamentos(_: dict = Depends(require_auth)):
    return catalogos_service.listar_medicamentos()


@router.get('/tipos-orden', response_model=list[TipoOrdenResponse])
def listar_tipos_orden(_: dict = Depends(require_auth)):
    return catalogos_service.listar_tipos_orden()


@router.get('/estaciones')
def listar_estaciones(q: str | None = None, activo: bool | None = True, _: dict = Depends(require_auth)):
    return CRUDS['estaciones'].list(q=q, activo=activo)


@router.get('/prioridades-turno')
def listar_prioridades_turno(q: str | None = None, activo: bool | None = True, _: dict = Depends(require_auth)):
    return CRUDS['prioridades-turno'].list(q=q, activo=activo)


@router.get('/principios-activos')
def listar_principios_activos(q: str | None = None, activo: bool | None = True, _: dict = Depends(require_auth)):
    return CRUDS['principios-activos'].list(q=q, activo=activo)


@router.get('/{catalogo}/{item_id}')
def obtener_catalogo(catalogo: str, item_id: int, _: dict = Depends(require_auth)):
    return get_crud(catalogo).get(item_id)


@router.post('/{catalogo}')
def crear_catalogo(catalogo: str, payload: dict, _: dict = Depends(require_auth)):
    if catalogo in CATALOG_PREFIXES and not payload.get('codigo') and not payload.get('Codigo'):
        payload = {**payload, 'codigo': _generar_codigo_catalogo(CATALOG_PREFIXES[catalogo])}
    return get_crud(catalogo).create(payload)


@router.put('/{catalogo}/{item_id}')
def actualizar_catalogo(catalogo: str, item_id: int, payload: dict, _: dict = Depends(require_auth)):
    return get_crud(catalogo).update(item_id, payload)


@router.patch('/{catalogo}/{item_id}/estado')
def cambiar_estado_catalogo(catalogo: str, item_id: int, payload: EstadoActivoRequest, _: dict = Depends(require_auth)):
    return get_crud(catalogo).set_active(item_id, payload.activo)


def _generar_codigo_catalogo(prefix: str) -> str:
    return f'{prefix}-{uuid4().hex[:8].upper()}'
