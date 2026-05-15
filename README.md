# Clinica Integral

Proyecto full stack para la gestion de una clinica: backend FastAPI, frontend React/Vite, SQL Server, Metabase, Prometheus y Grafana.

## Levantar con Docker

Requisitos:
- Docker Desktop o Docker Engine con Docker Compose.

Ejecutar desde la raiz del proyecto:

```bash
docker compose up --build
```

Servicios principales:
- Frontend: http://localhost:8080
- Backend API: http://localhost:8000
- Documentacion API: http://localhost:8000/docs
- Grafana: http://localhost:3000 (`admin` / `admin`)
- Metabase: http://localhost:3001
- Prometheus: http://localhost:9090
- SQL Server: `localhost,1433` (`sa` / `Clinica_2026_Sql!`)

El servicio `db-init` espera a SQL Server y aplica `sql/clinica_integral.sql` mas las migraciones de `sql/migraciones`. Si la base ya existe, omite la carga inicial.

Para reiniciar todo desde cero, incluyendo los datos:

```bash
docker compose down -v
docker compose up --build
```

## Estructura

- `Backend/`: API FastAPI modular.
- `Frontend/`: interfaz React/Vite servida con Nginx en Docker.
- `sql/`: esquema base, migraciones y consultas para Metabase.
- `observability/`: configuracion de Prometheus y Grafana.
- `docker-compose.yml`: orquesta la aplicacion completa.

## Subir a GitHub

Este proyecto ya queda preparado para Git con `.gitignore`, sin subir dependencias locales, caches, PDF, Word ni PowerPoint.

```bash
git init
git add .
git status
git commit -m "Preparar proyecto Clinica Integral para Docker"
git branch -M main
git remote add origin https://github.com/USUARIO/REPOSITORIO.git
git push -u origin main
```

Cambiar `USUARIO/REPOSITORIO` por el repositorio del grupo.

## Archivos que no se suben

Se excluyen automaticamente:
- `Backend/venv/`
- `Frontend/node_modules/`
- `__pycache__/`
- `.env`
- `*.pdf`, `*.doc`, `*.docx`, `*.ppt`, `*.pptx`

Los README si quedan incluidos.

