from dataclasses import dataclass
from typing import Any

import pyodbc
from fastapi import HTTPException

from app.core.database import get_connection


@dataclass(frozen=True)
class CrudConfig:
    table: str
    pk: str
    fields: dict[str, str]
    searchable: tuple[str, ...] = ()
    active_column: str | None = 'Activo'
    order_by: str | None = None


def row_to_dict(cursor, row) -> dict[str, Any]:
    columns = [column[0] for column in cursor.description]
    return dict(zip(columns, row))


def rows_to_dicts(cursor) -> list[dict[str, Any]]:
    return [row_to_dict(cursor, row) for row in cursor.fetchall()]


def normalize_payload(payload: dict[str, Any], config: CrudConfig, *, partial: bool = False) -> dict[str, Any]:
    data: dict[str, Any] = {}
    for api_field, db_field in config.fields.items():
        if api_field in payload:
            data[db_field] = payload[api_field]
        elif db_field in payload:
            data[db_field] = payload[db_field]

    if not partial and not data:
        raise HTTPException(status_code=400, detail='SIN_DATOS')
    if partial and not data:
        raise HTTPException(status_code=400, detail='SIN_CAMBIOS')
    return data


def handle_db_error(exc: pyodbc.Error) -> None:
    message = ' '.join(str(arg) for arg in exc.args)
    if 'UNIQUE' in message or 'duplicate' in message.lower() or 'duplic' in message.lower():
        raise HTTPException(status_code=409, detail='REGISTRO_DUPLICADO') from exc
    if 'FOREIGN KEY' in message:
        raise HTTPException(status_code=409, detail='REFERENCIA_INVALIDA') from exc
    if 'CHECK' in message:
        raise HTTPException(status_code=400, detail='VALIDACION_BASE_DATOS') from exc
    raise exc


class CrudRepository:
    def __init__(self, config: CrudConfig):
        self.config = config

    def list(self, q: str | None = None, activo: bool | None = None) -> list[dict[str, Any]]:
        where: list[str] = []
        params: list[Any] = []

        if self.config.active_column and activo is not None:
            where.append(f'{self.config.active_column} = ?')
            params.append(1 if activo else 0)

        if q and self.config.searchable:
            terms = []
            for column in self.config.searchable:
                terms.append(f'{column} LIKE ?')
                params.append(f'%{q}%')
            where.append(f"({' OR '.join(terms)})")

        sql = f'SELECT * FROM {self.config.table}'
        if where:
            sql += ' WHERE ' + ' AND '.join(where)
        if self.config.order_by:
            sql += f' ORDER BY {self.config.order_by}'

        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(sql, *params)
            return rows_to_dicts(cursor)

    def get(self, item_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                f'SELECT * FROM {self.config.table} WHERE {self.config.pk} = ?',
                item_id,
            )
            row = cursor.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail='REGISTRO_NO_EXISTE')
            return row_to_dict(cursor, row)

    def create(self, payload: dict[str, Any]) -> dict[str, Any]:
        data = normalize_payload(payload, self.config)
        columns = list(data.keys())
        placeholders = ', '.join('?' for _ in columns)
        column_sql = ', '.join(columns)

        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    f"""
                    INSERT INTO {self.config.table} ({column_sql})
                    OUTPUT INSERTED.*
                    VALUES ({placeholders})
                    """,
                    *[data[column] for column in columns],
                )
                row = cursor.fetchone()
                connection.commit()
                return row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                handle_db_error(exc)

    def update(self, item_id: int, payload: dict[str, Any]) -> dict[str, Any]:
        data = normalize_payload(payload, self.config, partial=True)
        assignments = ', '.join(f'{column} = ?' for column in data)

        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    f"""
                    UPDATE {self.config.table}
                    SET {assignments}
                    OUTPUT INSERTED.*
                    WHERE {self.config.pk} = ?
                    """,
                    *list(data.values()),
                    item_id,
                )
                row = cursor.fetchone()
                if not row:
                    raise HTTPException(status_code=404, detail='REGISTRO_NO_EXISTE')
                connection.commit()
                return row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                handle_db_error(exc)

    def set_active(self, item_id: int, activo: bool) -> dict[str, Any]:
        if not self.config.active_column:
            raise HTTPException(status_code=409, detail='ENTIDAD_SIN_ESTADO_ACTIVO')

        with get_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                f"""
                UPDATE {self.config.table}
                SET {self.config.active_column} = ?
                OUTPUT INSERTED.*
                WHERE {self.config.pk} = ?
                """,
                1 if activo else 0,
                item_id,
            )
            row = cursor.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail='REGISTRO_NO_EXISTE')
            connection.commit()
            return row_to_dict(cursor, row)

    def delete(self, item_id: int) -> dict[str, Any]:
        with get_connection() as connection:
            cursor = connection.cursor()
            try:
                cursor.execute(
                    f'DELETE FROM {self.config.table} OUTPUT DELETED.* WHERE {self.config.pk} = ?',
                    item_id,
                )
                row = cursor.fetchone()
                if not row:
                    raise HTTPException(status_code=404, detail='REGISTRO_NO_EXISTE')
                connection.commit()
                return row_to_dict(cursor, row)
            except pyodbc.Error as exc:
                connection.rollback()
                handle_db_error(exc)
