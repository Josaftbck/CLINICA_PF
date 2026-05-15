from datetime import date, datetime, time, timedelta
from typing import Any

from fastapi import APIRouter, Depends, HTTPException

from app.core.database import get_connection
from app.core.security import decode_access_token
from app.modules.common.crud import CrudConfig, CrudRepository, rows_to_dicts
from app.modules.common.schemas import EstadoActivoRequest

router = APIRouter(prefix='/agenda', tags=['Agenda'])

horarios_repo = CrudRepository(
    CrudConfig(
        table='age.HorariosMedico',
        pk='IdHorario',
        fields={
            'id_medico': 'IdMedico',
            'id_sede': 'IdSede',
            'id_servicio': 'IdServicio',
            'dia_semana': 'DiaSemana',
            'hora_inicio': 'HoraInicio',
            'hora_fin': 'HoraFin',
            'minutos_slot': 'MinutosSlot',
            'capacidad_por_slot': 'CapacidadPorSlot',
            'vigente_desde': 'VigenteDesde',
            'vigente_hasta': 'VigenteHasta',
            'activo': 'Activo',
        },
        active_column='Activo',
        order_by='IdMedico, DiaSemana, HoraInicio',
    )
)

slots_repo = CrudRepository(
    CrudConfig(
        table='age.SlotsCita',
        pk='IdSlot',
        fields={
            'id_sede': 'IdSede',
            'id_servicio': 'IdServicio',
            'id_medico': 'IdMedico',
            'id_estacion': 'IdEstacion',
            'inicio_slot': 'InicioSlot',
            'fin_slot': 'FinSlot',
            'capacidad': 'Capacidad',
            'estado': 'Estado',
        },
        active_column=None,
        order_by='InicioSlot DESC',
    )
)


def usuario_actual_id(token_payload: dict = Depends(decode_access_token)) -> int:
    return int(token_payload['sub'])


@router.get('/horarios-medico')
def listar_horarios(q: str | None = None, activo: bool | None = True, _: int = Depends(usuario_actual_id)):
    return horarios_repo.list(q=q, activo=activo)


@router.get('/horarios-medico/{horario_id}')
def obtener_horario(horario_id: int, _: int = Depends(usuario_actual_id)):
    return horarios_repo.get(horario_id)


@router.post('/horarios-medico')
def crear_horario(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return horarios_repo.create(payload)


@router.put('/horarios-medico/{horario_id}')
def actualizar_horario(horario_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return horarios_repo.update(horario_id, payload)


@router.patch('/horarios-medico/{horario_id}/estado')
def cambiar_estado_horario(horario_id: int, payload: EstadoActivoRequest, _: int = Depends(usuario_actual_id)):
    return horarios_repo.set_active(horario_id, payload.activo)


@router.get('/slots')
def listar_slots(
    id_sede: int | None = None,
    id_servicio: int | None = None,
    fecha: date | None = None,
    estado: str | None = None,
    _: int = Depends(usuario_actual_id),
):
    where: list[str] = []
    params: list[Any] = []
    if id_sede is not None:
        where.append('IdSede = ?')
        params.append(id_sede)
    if id_servicio is not None:
        where.append('IdServicio = ?')
        params.append(id_servicio)
    if fecha is not None:
        where.append('CAST(InicioSlot AS DATE) = ?')
        params.append(fecha)
    if estado:
        where.append('Estado = ?')
        params.append(estado)

    sql = 'SELECT TOP (500) * FROM age.SlotsCita'
    if where:
        sql += ' WHERE ' + ' AND '.join(where)
    sql += ' ORDER BY InicioSlot DESC'

    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(sql, *params)
        return rows_to_dicts(cursor)


@router.get('/slots/{slot_id}')
def obtener_slot(slot_id: int, _: int = Depends(usuario_actual_id)):
    return slots_repo.get(slot_id)


@router.put('/slots/{slot_id}')
def actualizar_slot(slot_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    return slots_repo.update(slot_id, payload)


@router.patch('/slots/{slot_id}/estado')
def cambiar_estado_slot(slot_id: int, payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    estado = payload.get('estado') or payload.get('Estado')
    if not estado:
        raise HTTPException(status_code=400, detail='ESTADO_REQUERIDO')
    return slots_repo.update(slot_id, {'estado': estado})


@router.post('/slots/generar')
def generar_slots(payload: dict[str, Any], _: int = Depends(usuario_actual_id)):
    desde = date.fromisoformat(payload['desde'])
    hasta = date.fromisoformat(payload['hasta'])
    if hasta < desde:
        raise HTTPException(status_code=400, detail='RANGO_FECHAS_INVALIDO')

    id_medico = payload.get('id_medico')
    creados = 0
    omitidos = 0

    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT *
            FROM age.HorariosMedico
            WHERE Activo = 1
              AND VigenteDesde <= ?
              AND (VigenteHasta IS NULL OR VigenteHasta >= ?)
              AND (? IS NULL OR IdMedico = ?)
            """,
            hasta,
            desde,
            id_medico,
            id_medico,
        )
        horarios = rows_to_dicts(cursor)

        current = desde
        while current <= hasta:
            dia_semana = current.isoweekday()
            for horario in horarios:
                if int(horario['DiaSemana']) != dia_semana:
                    continue

                inicio = _combine(current, horario['HoraInicio'])
                fin_jornada = _combine(current, horario['HoraFin'])
                minutos = int(horario['MinutosSlot'])
                while inicio + timedelta(minutes=minutos) <= fin_jornada:
                    fin = inicio + timedelta(minutes=minutos)
                    cursor.execute(
                        """
                        IF NOT EXISTS (
                            SELECT 1
                            FROM age.SlotsCita
                            WHERE IdSede = ?
                              AND IdServicio = ?
                              AND ISNULL(IdMedico, 0) = ISNULL(?, 0)
                              AND InicioSlot = ?
                        )
                        BEGIN
                            INSERT INTO age.SlotsCita (
                                IdSede, IdServicio, IdMedico, IdEstacion,
                                InicioSlot, FinSlot, Capacidad, Estado
                            )
                            VALUES (?, ?, ?, NULL, ?, ?, ?, 'DISPONIBLE')
                        END
                        """,
                        horario['IdSede'],
                        horario['IdServicio'],
                        horario['IdMedico'],
                        inicio,
                        horario['IdSede'],
                        horario['IdServicio'],
                        horario['IdMedico'],
                        inicio,
                        fin,
                        horario['CapacidadPorSlot'],
                    )
                    if cursor.rowcount and cursor.rowcount > 0:
                        creados += 1
                    else:
                        omitidos += 1
                    inicio = fin
            current += timedelta(days=1)

        connection.commit()

    return {'creados': creados, 'omitidos': omitidos, 'desde': desde, 'hasta': hasta}


def _combine(day: date, value: time | str) -> datetime:
    if isinstance(value, str):
        value = time.fromisoformat(value)
    return datetime.combine(day, value)
