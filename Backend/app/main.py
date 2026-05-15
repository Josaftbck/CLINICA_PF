from fastapi import FastAPI, Response
from app.core.config import settings
from app.core.metrics import metrics_middleware, render_metrics
from app.modules.auth.router import router as auth_router
from app.modules.usuarios.router import router as usuarios_router
from app.modules.catalogos.router import router as catalogos_router
from app.modules.pacientes.router import router as pacientes_router
from app.modules.citas.router import router as citas_router
from app.modules.turnos.router import pantalla_router, router as turnos_router
from app.modules.consulta_clinica.router import router as consulta_router
from app.modules.recetas.router import router as recetas_router
from app.modules.ordenes.router import router as ordenes_router
from app.modules.auditoria.router import router as auditoria_router
from app.modules.agenda.router import router as agenda_router
from app.modules.bi.router import router as bi_router
from app.modules.configuracion.router import router as configuracion_router
from app.modules.paneles.router import router as paneles_router
from app.modules.realtime.router import router as realtime_router

app = FastAPI(title=settings.APP_NAME, debug=settings.APP_DEBUG)
app.middleware('http')(metrics_middleware)

app.include_router(auth_router, prefix=settings.API_PREFIX)
app.include_router(usuarios_router, prefix=settings.API_PREFIX)
app.include_router(catalogos_router, prefix=settings.API_PREFIX)
app.include_router(pacientes_router, prefix=settings.API_PREFIX)
app.include_router(citas_router, prefix=settings.API_PREFIX)
app.include_router(turnos_router, prefix=settings.API_PREFIX)
app.include_router(pantalla_router, prefix=settings.API_PREFIX)
app.include_router(consulta_router, prefix=settings.API_PREFIX)
app.include_router(recetas_router, prefix=settings.API_PREFIX)
app.include_router(ordenes_router, prefix=settings.API_PREFIX)
app.include_router(auditoria_router, prefix=settings.API_PREFIX)
app.include_router(agenda_router, prefix=settings.API_PREFIX)
app.include_router(configuracion_router, prefix=settings.API_PREFIX)
app.include_router(paneles_router, prefix=settings.API_PREFIX)
app.include_router(realtime_router, prefix=settings.API_PREFIX)
app.include_router(bi_router, prefix=settings.API_PREFIX)


@app.get('/')
def root():
    return {'message': 'Clinica Integral API activa'}


@app.get('/metrics', include_in_schema=False)
def metrics():
    return Response(render_metrics(), media_type='text/plain; version=0.0.4')
