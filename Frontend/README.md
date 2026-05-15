# Clínica Integral Frontend

Frontend base en React + Vite para Clínica Integral.

## Alcance actual

Esta fase incluye únicamente:

- Login
- Manejo simple de JWT
- Ruta protegida `/dashboard`
- Consumo de `POST /api/auth/login`
- Consumo de `GET /api/auth/me`
- Módulo de citas
- Consumo de reserva, confirmación, cancelación y reprogramación de citas
- Módulo de turnos de Semana 4
- Pantalla pública de cola con refresco por polling

No incluye consulta clínica, recetas, órdenes, auditoría, reportes, DW ni Metabase.

La tabla de citas consume `GET /api/citas` y los formularios cargan sedes, especialidades, servicios y slots disponibles desde el backend.
La vista de turnos consume tickets, prioridades, catálogos y pantalla pública desde el backend.

## Instalar dependencias

```bash
cd Frontend
npm install
```

## Configurar backend

Crear un archivo `.env` a partir de `.env.example`:

```bash
cp .env.example .env
```

Para desarrollo local con Vite, puede quedarse así:

```env
VITE_API_BASE_URL=/api
```

Vite redirige `/api` hacia `http://localhost:8000` usando el proxy configurado en `vite.config.js`.

## Correr el frontend

Primero levantar el backend:

```bash
cd ../Backend
source venv/bin/activate
uvicorn app.main:app --reload
```

Luego levantar React:

```bash
cd ../Frontend
npm run dev
```

Abrir:

```text
http://localhost:5173
```

## Probar login

Credenciales semilla:

```text
Usuario: admin
Password: Admin123!
```

Si el login es correcto, el frontend guarda el JWT en `localStorage`, consulta `/api/auth/me` y redirige a `/dashboard`.

## Probar citas

Entrar a:

```text
http://localhost:5173/citas
```

Endpoints usados:

```text
POST /api/reservar/cita
POST /api/reservar/cita/{id}/confirmar
POST /api/reservar/cita/{id}/cancelar
POST /api/reservar/cita/{id}/reprogramar
```

Para datos de prueba de Semana 3, usar los IDs generados por `sql/migraciones/003_semana3_g1_seed.sql`.

## Probar turnos

Entrar a:

```text
http://localhost:5173/turnos
```

La pantalla respeta la paleta y estructura actual. Permite:

- Ver cola operativa.
- Generar turno.
- Seleccionar paciente, sede, servicio y prioridad.
- Llamar siguiente.
- Ver pantalla pública de turno actual y próximos cinco.
- Finalizar, marcar no-show o cancelar turnos llamados.

Endpoints usados:

```text
GET  /api/tickets/prioridades
GET  /api/tickets
POST /api/tickets/generar
POST /api/tickets/siguiente
POST /api/tickets/{turno_id}/finalizar
GET  /api/pantalla/cola
```

Antes de probar, ejecutar migraciones de Semana 4:

```bash
sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/004_semana4_turnos_observabilidad.sql

sqlcmd -S 127.0.0.1,1433 -U sa -P 'Clinica_2026_Sql!' -C \
  -i ../sql/migraciones/005_semana4_pantalla_fairness.sql
```
