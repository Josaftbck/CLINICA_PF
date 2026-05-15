from __future__ import annotations

from collections.abc import Iterable

import pyodbc

from app.core.database import get_connection


def _escape(value: str) -> str:
    return value.replace('\\', r'\\').replace('"', r'\"').replace('\n', r'\n')


def _labels(**labels: str) -> str:
    return ','.join(f'{key}="{_escape(str(value))}"' for key, value in labels.items())


def _metric(name: str, value: int | float, **labels: str) -> str:
    label_text = f'{{{_labels(**labels)}}}' if labels else ''
    return f'{name}{label_text} {value}'


def _fetch_pairs(cursor, query: str) -> Iterable[tuple[str, int | float]]:
    cursor.execute(query)
    for row in cursor.fetchall():
        yield str(row[0]), row[1] or 0


def collect_database_metrics() -> list[str]:
    lines = [
        '# HELP clinica_db_up Estado de conexion a SQL Server.',
        '# TYPE clinica_db_up gauge',
        '# HELP clinica_db_size_mb Tamano actual de la base de datos en MB.',
        '# TYPE clinica_db_size_mb gauge',
        '# HELP clinica_db_sessions Sesiones activas conectadas a la base.',
        '# TYPE clinica_db_sessions gauge',
        '# HELP clinica_db_table_rows Filas aproximadas por tabla monitoreada.',
        '# TYPE clinica_db_table_rows gauge',
        '# HELP clinica_db_citas_estado Citas agrupadas por estado.',
        '# TYPE clinica_db_citas_estado gauge',
        '# HELP clinica_db_turnos_estado Turnos agrupados por estado.',
        '# TYPE clinica_db_turnos_estado gauge',
        '# HELP clinica_db_slots_capacidad Capacidad total de slots.',
        '# TYPE clinica_db_slots_capacidad gauge',
        '# HELP clinica_db_slots_reservados Total de cupos reservados en slots.',
        '# TYPE clinica_db_slots_reservados gauge',
        '# HELP clinica_db_slots_confirmados Total de cupos confirmados en slots.',
        '# TYPE clinica_db_slots_confirmados gauge',
    ]

    try:
        with get_connection() as connection:
            cursor = connection.cursor()
            lines.append(_metric('clinica_db_up', 1))

            cursor.execute('SELECT DB_NAME() AS BaseDatos, SUM(size) * 8.0 / 1024.0 AS SizeMb FROM sys.database_files')
            row = cursor.fetchone()
            database = row[0]
            db_lines = []
            db_lines.append(_metric('clinica_db_size_mb', float(row[1] or 0), database=database))

            cursor.execute(
                """
                SELECT COUNT(1) AS Sesiones
                FROM sys.dm_exec_sessions
                WHERE is_user_process = 1
                """
            )
            db_lines.append(_metric('clinica_db_sessions', int(cursor.fetchone()[0] or 0), database=database))

            for table, rows in _fetch_pairs(
                cursor,
                """
                SELECT CONCAT(OBJECT_SCHEMA_NAME(object_id), '.', OBJECT_NAME(object_id)) AS Tabla,
                       SUM(row_count) AS Filas
                FROM sys.dm_db_partition_stats
                WHERE index_id IN (0, 1)
                  AND OBJECT_SCHEMA_NAME(object_id) IN ('seg','cat','pac','age','tur','cli','rec','ord','aud')
                GROUP BY object_id
                """,
            ):
                db_lines.append(_metric('clinica_db_table_rows', int(rows), database=database, table=table))

            for estado, total in _fetch_pairs(
                cursor,
                """
                SELECT Estado, COUNT(1) AS Total
                FROM age.Citas
                GROUP BY Estado
                """,
            ):
                db_lines.append(_metric('clinica_db_citas_estado', int(total), database=database, estado=estado))

            for estado, total in _fetch_pairs(
                cursor,
                """
                SELECT Estado, COUNT(1) AS Total
                FROM tur.Turnos
                GROUP BY Estado
                """,
            ):
                db_lines.append(_metric('clinica_db_turnos_estado', int(total), database=database, estado=estado))

            cursor.execute(
                """
                SELECT
                    SUM(Capacidad) AS Capacidad,
                    SUM(ConteoReservado) AS Reservados,
                    SUM(ConteoConfirmado) AS Confirmados
                FROM age.SlotsCita
                """
            )
            row = cursor.fetchone()
            db_lines.append(_metric('clinica_db_slots_capacidad', int(row[0] or 0), database=database))
            db_lines.append(_metric('clinica_db_slots_reservados', int(row[1] or 0), database=database))
            db_lines.append(_metric('clinica_db_slots_confirmados', int(row[2] or 0), database=database))
            lines.extend(db_lines)
    except pyodbc.Error as exc:
        code = str(exc.args[0]) if exc.args else 'PYODBC_ERROR'
        lines.append(_metric('clinica_db_up', 0, error=code))

    return lines
