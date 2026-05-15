from __future__ import annotations

import threading
import time
from collections import defaultdict
from collections.abc import Awaitable, Callable

from fastapi import Request, Response

from app.core.db_metrics import collect_database_metrics


_LOCK = threading.Lock()
_REQUESTS: dict[tuple[str, str, str], int] = defaultdict(int)
_DURATIONS: dict[tuple[str, str, str], float] = defaultdict(float)
_BUCKETS = (0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0, 10.0)
_HISTOGRAM: dict[tuple[str, str, str, str], int] = defaultdict(int)


def _normalizar_path(request: Request) -> str:
    route = request.scope.get('route')
    if route and getattr(route, 'path', None):
        return route.path
    return request.url.path


def _escape(value: str) -> str:
    return value.replace('\\', r'\\').replace('"', r'\"').replace('\n', r'\n')


def _labels(**labels: str) -> str:
    return ','.join(f'{key}="{_escape(value)}"' for key, value in labels.items())


async def metrics_middleware(
    request: Request,
    call_next: Callable[[Request], Awaitable[Response]],
) -> Response:
    inicio = time.perf_counter()
    status = '500'

    try:
        response = await call_next(request)
        status = str(response.status_code)
        return response
    finally:
        duracion = time.perf_counter() - inicio
        method = request.method
        path = _normalizar_path(request)

        with _LOCK:
            _REQUESTS[(method, path, status)] += 1
            _DURATIONS[(method, path, status)] += duracion
            for bucket in _BUCKETS:
                if duracion <= bucket:
                    _HISTOGRAM[(method, path, status, str(bucket))] += 1
            _HISTOGRAM[(method, path, status, '+Inf')] += 1


def render_metrics() -> str:
    lines = [
        '# HELP clinica_http_requests_total Total de solicitudes HTTP procesadas.',
        '# TYPE clinica_http_requests_total counter',
    ]

    with _LOCK:
        requests = dict(_REQUESTS)
        durations = dict(_DURATIONS)
        histogram = dict(_HISTOGRAM)

    for (method, path, status), value in sorted(requests.items()):
        lines.append(
            'clinica_http_requests_total'
            f'{{{_labels(method=method, path=path, status=status)}}} {value}'
        )

    lines.extend(
        [
            '# HELP clinica_http_request_duration_seconds_sum Duracion acumulada de solicitudes HTTP.',
            '# TYPE clinica_http_request_duration_seconds_sum counter',
        ]
    )
    for (method, path, status), value in sorted(durations.items()):
        lines.append(
            'clinica_http_request_duration_seconds_sum'
            f'{{{_labels(method=method, path=path, status=status)}}} {value:.6f}'
        )

    lines.extend(
        [
            '# HELP clinica_http_request_duration_seconds Duracion de solicitudes HTTP por bucket.',
            '# TYPE clinica_http_request_duration_seconds histogram',
        ]
    )
    for (method, path, status, bucket), value in sorted(histogram.items()):
        lines.append(
            'clinica_http_request_duration_seconds_bucket'
            f'{{{_labels(method=method, path=path, status=status, le=bucket)}}} {value}'
        )

    lines.extend(collect_database_metrics())

    return '\n'.join(lines) + '\n'
