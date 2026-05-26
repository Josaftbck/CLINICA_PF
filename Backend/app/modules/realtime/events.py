from typing import Any


def turno_event_payload(turno: Any) -> dict[str, Any]:
    data = turno.model_dump(mode='json') if hasattr(turno, 'model_dump') else dict(turno)
    return {
        'idTurno': data.get('id_turno'),
        'numeroTurno': data.get('numero_turno'),
        'estado': data.get('estado'),
        'idCita': data.get('id_cita'),
        'idPaciente': data.get('id_paciente'),
        'paciente': data.get('paciente'),
        'idSede': data.get('id_sede'),
        'sede': data.get('sede'),
        'idServicio': data.get('id_servicio'),
        'servicio': data.get('servicio'),
        'idEstacion': data.get('id_estacion'),
        'estacion': data.get('estacion'),
        'idPrioridad': data.get('id_prioridad'),
        'prioridad': data.get('prioridad'),
        'emitidoEn': data.get('emitido_en'),
        'llamadoEn': data.get('llamado_en'),
    }


def turno_channels(turno: Any) -> list[str]:
    data = turno.model_dump(mode='json') if hasattr(turno, 'model_dump') else dict(turno)
    channels = [
        f"pantalla:{data.get('id_sede')}:{data.get('id_servicio')}",
        f"recepcion:{data.get('id_sede')}",
        f"supervisor:{data.get('id_sede')}",
        'admin',
    ]
    if data.get('id_estacion'):
        channels.append(f"estacion:{data.get('id_estacion')}")
    return channels
